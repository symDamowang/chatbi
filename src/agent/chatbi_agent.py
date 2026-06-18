from __future__ import annotations

import json
from dataclasses import asdict, dataclass
from decimal import Decimal
from typing import Any

from src.config import Settings
from src.db.mysql_client import MySQLClient
from src.llm.deepseek_client import DeepSeekClient
from src.semantic.loader import SemanticLayer, load_semantic_layer
from src.sql_guard.guard import SQLGuard


@dataclass
class ChatBIResult:
    success: bool
    answer: str
    sql: str = ""
    rows: list[dict[str, Any]] | None = None
    chart: dict[str, Any] | None = None
    error: str = ""
    plan: dict[str, Any] | None = None

    def debug_json(self) -> str:
        return json.dumps(asdict(self), ensure_ascii=False, default=str, indent=2)


class ChatBIAgent:
    def __init__(
        self,
        llm: DeepSeekClient,
        db: MySQLClient,
        semantic_layer: SemanticLayer,
        guard: SQLGuard,
    ):
        self.llm = llm
        self.db = db
        self.semantic_layer = semantic_layer
        self.guard = guard

    @classmethod
    def from_settings(cls, settings: Settings) -> "ChatBIAgent":
        semantic_layer = load_semantic_layer(settings.semantic_layer_path)
        return cls(
            llm=DeepSeekClient(settings),
            db=MySQLClient(settings),
            semantic_layer=semantic_layer,
            guard=SQLGuard(semantic_layer.allowed_tables),
        )

    def ask(self, question: str) -> ChatBIResult:
        try:
            plan = self._generate_sql_plan(question)
            sql = self.guard.validate_and_rewrite(plan["sql"])
            rows = self._normalize_rows(self.db.query(sql))
            answer = self._explain_result(question, sql, rows)
            return ChatBIResult(
                success=True,
                answer=answer,
                sql=sql,
                rows=rows,
                chart=plan.get("chart"),
                plan=plan,
            )
        except Exception as exc:
            return ChatBIResult(
                success=False,
                answer=f"这次查询没有成功：{exc}",
                error=str(exc),
            )

    def _generate_sql_plan(self, question: str) -> dict[str, Any]:
        templated_plan = self._try_template_plan(question)
        if templated_plan:
            return templated_plan

        messages = [
            {
                "role": "system",
                "content": (
                    "你是一个生产级 ChatBI SQL 规划器。"
                    "只能基于给定语义层生成 MySQL SELECT 查询。"
                    "不要使用 SELECT *。不要生成写入、删除、建表、改表语句。"
                    "输出必须是 JSON，不要包裹 Markdown。"
                    "JSON 字段：intent, metrics, dimensions, sql, chart。"
                    "chart 字段格式：{\"type\":\"bar|line|table\", \"x\":\"字段名\", \"y\":\"字段名\"}。"
                    "当前演示日期是 2026-06-12；上周按 2026-06-01 到 2026-06-07 处理；本月按 2026-06。"
                ),
            },
            {
                "role": "user",
                "content": (
                    f"语义层如下：\n{self.semantic_layer.to_prompt_text()}\n\n"
                    f"用户问题：{question}\n"
                    "请生成可以直接在 MySQL 执行的 SQL。"
                ),
            },
        ]
        content = self.llm.chat(messages)
        return self._parse_json(content)

    @staticmethod
    def _try_template_plan(question: str) -> dict[str, Any] | None:
        if "流失" not in question:
            return None
        if not any(keyword in question for keyword in ["原因", "分析", "为什么", "为何"]):
            return None

        city_name = "南京"
        for candidate in ["南京", "苏州", "无锡", "常州", "徐州", "南通"]:
            if candidate in question:
                city_name = candidate
                break

        product_name = "宽带" if "宽带" in question else "宽带"
        sql = f"""
SELECT
  u.city_name,
  u.product_name,
  ROUND(SUM(u.churn_user_cnt) / NULLIF(SUM(u.active_user_cnt), 0) * 100, 2) AS churn_rate_pct,
  SUM(u.churn_user_cnt) AS churn_user_cnt,
  SUM(u.active_user_cnt) AS active_user_cnt,
  (
    SELECT SUM(c.valid_complaint_cnt)
    FROM dws_complaint_daily c
    WHERE c.city_name = u.city_name
      AND c.product_name = u.product_name
      AND c.stat_date BETWEEN '2026-06-01' AND '2026-06-12'
  ) AS complaint_count,
  (
    SELECT SUM(c.valid_complaint_cnt)
    FROM dws_complaint_daily c
    WHERE c.city_name = u.city_name
      AND c.product_name = u.product_name
      AND c.complaint_type = '掉线'
      AND c.stat_date BETWEEN '2026-06-01' AND '2026-06-12'
  ) AS offline_complaint_count,
  (
    SELECT ROUND(SUM(q.poor_quality_user_cnt) / NULLIF(SUM(q.total_user_cnt), 0) * 100, 2)
    FROM dws_network_quality_daily q
    WHERE q.city_name = u.city_name
      AND q.product_name = u.product_name
      AND q.stat_date BETWEEN '2026-06-01' AND '2026-06-12'
  ) AS poor_quality_rate_pct,
  (
    SELECT SUM(q.offline_alarm_cnt)
    FROM dws_network_quality_daily q
    WHERE q.city_name = u.city_name
      AND q.product_name = u.product_name
      AND q.stat_date BETWEEN '2026-06-01' AND '2026-06-12'
  ) AS offline_alarm_count,
  (
    SELECT ROUND(AVG(q.avg_latency_ms), 2)
    FROM dws_network_quality_daily q
    WHERE q.city_name = u.city_name
      AND q.product_name = u.product_name
      AND q.stat_date BETWEEN '2026-06-01' AND '2026-06-12'
  ) AS avg_latency_ms
FROM dws_user_monthly u
WHERE u.city_name = '{city_name}'
  AND u.product_name = '{product_name}'
  AND u.stat_month = '2026-06-01'
GROUP BY u.city_name, u.product_name
""".strip()
        return {
            "intent": "churn_reason_analysis",
            "metrics": [
                "churn_rate",
                "complaint_count",
                "offline_complaint_count",
                "poor_quality_rate",
                "offline_alarm_count",
            ],
            "dimensions": ["city_name", "product_name"],
            "sql": sql,
            "chart": {"type": "table", "x": "product_name", "y": "churn_rate_pct"},
        }

    def _explain_result(self, question: str, sql: str, rows: list[dict[str, Any]]) -> str:
        messages = [
            {
                "role": "system",
                "content": (
                    "你是电信经营分析助手。根据用户问题、SQL 和查询结果，"
                    "用中文给出简洁可信的业务解释。不要编造结果里没有的数据。"
                ),
            },
            {
                "role": "user",
                "content": (
                    f"用户问题：{question}\n\n"
                    f"SQL：\n{sql}\n\n"
                    f"查询结果 JSON：\n{json.dumps(rows, ensure_ascii=False, default=str)}"
                ),
            },
        ]
        return self.llm.chat(messages, temperature=0.2)

    @staticmethod
    def _parse_json(content: str) -> dict[str, Any]:
        cleaned = content.strip()
        if cleaned.startswith("```"):
            cleaned = cleaned.strip("`")
            cleaned = cleaned.removeprefix("json").strip()
        data = json.loads(cleaned)
        if "sql" not in data:
            raise ValueError("模型输出缺少 sql 字段。")
        return data

    @staticmethod
    def _normalize_rows(rows: list[dict[str, Any]]) -> list[dict[str, Any]]:
        normalized: list[dict[str, Any]] = []
        for row in rows:
            normalized.append(
                {
                    key: float(value) if isinstance(value, Decimal) else value
                    for key, value in row.items()
                }
            )
        return normalized
