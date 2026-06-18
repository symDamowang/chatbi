from __future__ import annotations

import re

import sqlglot
from sqlglot import exp


class SQLGuard:
    def __init__(self, allowed_tables: set[str], default_limit: int = 200):
        self.allowed_tables = {table.lower() for table in allowed_tables}
        self.default_limit = default_limit

    def validate_and_rewrite(self, sql: str) -> str:
        normalized = sql.strip().rstrip(";")
        normalized = self._rewrite_month_literals(normalized)
        if not normalized:
            raise ValueError("SQL 为空。")

        if re.search(r"\b(insert|update|delete|drop|alter|truncate|create|replace)\b", normalized, re.I):
            raise ValueError("只允许只读 SELECT 查询。")

        parsed = sqlglot.parse_one(normalized, read="mysql")
        if not isinstance(parsed, exp.Select):
            raise ValueError("只允许 SELECT 查询。")

        if any(isinstance(node, exp.Star) for node in parsed.walk()):
            raise ValueError("禁止 SELECT *，请显式选择字段。")

        tables = {table.name.lower() for table in parsed.find_all(exp.Table)}
        forbidden = tables - self.allowed_tables
        if forbidden:
            raise ValueError(f"查询包含未授权表：{', '.join(sorted(forbidden))}")

        if parsed.find(exp.Limit) is None:
            normalized = f"{normalized} LIMIT {self.default_limit}"

        return normalized

    @staticmethod
    def _rewrite_month_literals(sql: str) -> str:
        # MySQL DATE columns reject 'YYYY-MM'. Normalize month filters to first day.
        return re.sub(
            r"(\bstat_month\s*(?:=|>=|<=|>|<)\s*)'(\d{4}-\d{2})'",
            r"\1'\2-01'",
            sql,
            flags=re.I,
        )
