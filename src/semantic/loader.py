from __future__ import annotations

from pathlib import Path
from typing import Any

import yaml


class SemanticLayer:
    def __init__(self, data: dict[str, Any]):
        self.data = data

    @property
    def allowed_tables(self) -> set[str]:
        return set(self.data.get("allowed_tables", []))

    def to_prompt_text(self) -> str:
        return yaml.safe_dump(self.data, allow_unicode=True, sort_keys=False)


def load_semantic_layer(path: Path) -> SemanticLayer:
    with path.open("r", encoding="utf-8") as f:
        return SemanticLayer(yaml.safe_load(f))
