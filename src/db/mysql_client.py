from __future__ import annotations

from typing import Any

from sqlalchemy import create_engine, text
from sqlalchemy.engine import Engine

from src.config import Settings


class MySQLClient:
    def __init__(self, settings: Settings):
        self.settings = settings
        self.engine = self._create_engine()

    def _create_engine(self) -> Engine:
        url = (
            f"mysql+pymysql://{self.settings.mysql_user}:"
            f"{self.settings.mysql_password}@{self.settings.mysql_host}:"
            f"{self.settings.mysql_port}/{self.settings.mysql_database}"
            "?charset=utf8mb4"
        )
        return create_engine(url, pool_pre_ping=True)

    def query(self, sql: str) -> list[dict[str, Any]]:
        with self.engine.connect() as conn:
            result = conn.execute(text(sql))
            return [dict(row._mapping) for row in result.fetchall()]
