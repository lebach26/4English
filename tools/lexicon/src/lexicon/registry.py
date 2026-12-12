"""Đọc sổ nguồn `config/sources.yaml` và quyết định nguồn nào được phân phối."""

from __future__ import annotations

from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

import yaml

CONFIG_PATH = Path(__file__).resolve().parents[2] / "config" / "sources.yaml"


@dataclass(frozen=True)
class SourceFile:
    name: str
    url: str | None = None
    path: str | None = None


@dataclass(frozen=True)
class Source:
    key: str
    name: str
    url: str
    category: str
    tier: int
    status: str
    distributable: str  # yes | no | unresolved
    license: dict[str, Any]
    quality_label: str = "trusted_structured"
    files: tuple[SourceFile, ...] = field(default_factory=tuple)
    reason: str = ""
    last_verified: str = ""

    @property
    def is_distributable(self) -> bool:
        """Chỉ `yes` mới được vào bản xuất dùng trong ứng dụng."""
        return self.distributable == "yes"

    @property
    def implemented(self) -> bool:
        return self.status == "implemented"


def _yesno(value: Any) -> str:
    # YAML đọc yes/no thành bool.
    if value is True:
        return "yes"
    if value is False:
        return "no"
    return str(value)


def load_registry(path: Path = CONFIG_PATH) -> dict[str, Source]:
    data = yaml.safe_load(path.read_text(encoding="utf-8"))
    out: dict[str, Source] = {}
    for key, raw in (data.get("sources") or {}).items():
        lic = {k: _yesno(v) for k, v in (raw.get("license") or {}).items()}
        out[key] = Source(
            key=key,
            name=raw["name"],
            url=raw.get("url", ""),
            category=raw["category"],
            tier=int(raw.get("tier", 3)),
            status=raw.get("status", "excluded"),
            distributable=_yesno(raw.get("distributable", "no")),
            license=lic,
            quality_label=raw.get("quality_label", "trusted_structured"),
            files=tuple(SourceFile(**f) for f in raw.get("files") or []),
            reason=raw.get("reason", ""),
            last_verified=str(raw.get("last_verified", "")),
        )
    return out


def validate_registry(sources: dict[str, Source]) -> list[str]:
    """Lỗi cấu hình: nguồn phân phối được mà giấy phép chưa rõ, v.v."""
    problems: list[str] = []
    for s in sources.values():
        lic = s.license
        if s.distributable not in {"yes", "no", "unresolved"}:
            problems.append(f"{s.key}: distributable phải là yes/no/unresolved")
        if s.is_distributable:
            for f in ("commercial_use", "redistribution"):
                if lic.get(f) != "yes":
                    problems.append(f"{s.key}: distributable=yes nhưng {f}={lic.get(f)}")
            if not lic.get("attribution"):
                problems.append(f"{s.key}: thiếu câu ghi nguồn")
        if s.implemented and not s.files:
            problems.append(f"{s.key}: implemented nhưng không có tệp")
    return problems
