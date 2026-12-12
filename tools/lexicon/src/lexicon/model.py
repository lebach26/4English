"""Mô hình dữ liệu chuẩn (canonical).

Giữ tách bạch: mục từ → nghĩa → bản dịch / ví dụ / quan hệ. Mỗi bản ghi đều có
`source` để truy ngược (provenance). Không bản ghi nào bị gộp giữa các nguồn:
hai nguồn cùng một từ dùng chung `entry_id` (cùng ngôn ngữ + từ chuẩn hóa) nhưng
mỗi nguồn giữ nghĩa riêng của mình.

Định danh ổn định: băm SHA-1 của các trường xác định bản ghi, nên chạy lại cho
cùng kết quả (idempotent) và không phụ thuộc thứ tự nhập.
"""

from __future__ import annotations

import hashlib
from dataclasses import dataclass, field

# Nhãn chất lượng — mô tả BẰNG CHỨNG thực tế, không phải "đã kiểm duyệt tay".
QUALITY_LABELS = {
    "source_editorial": "Nguồn có quy trình biên tập (ví dụ WordNet).",
    "trusted_structured": "Nhập từ nguồn có cấu trúc đáng tin, chưa kiểm tay.",
    "parallel_corpus_checked": "Cặp câu từ kho song ngữ, đã qua kiểm tra căn câu.",
    "heuristic": "Có chuẩn hóa / suy luận bằng luật.",
    "review": "Độ tin thấp, chờ xem xét.",
}


def stable_id(prefix: str, *parts: object) -> str:
    raw = "\x1f".join("" if p is None else str(p) for p in parts)
    return f"{prefix}_{hashlib.sha1(raw.encode('utf-8')).hexdigest()[:16]}"


@dataclass(frozen=True)
class Entry:
    language: str
    lemma: str
    normalized_lemma: str
    source: str
    source_ref: str = ""

    @property
    def entry_id(self) -> str:
        return stable_id("ent", self.language, self.normalized_lemma)


@dataclass(frozen=True)
class Sense:
    entry_id: str
    source: str
    source_ref: str
    order: int
    pos: str = ""
    definition: str | None = None
    definition_lang: str | None = None
    labels: tuple[str, ...] = ()

    @property
    def sense_id(self) -> str:
        return stable_id("sen", self.source, self.entry_id, self.source_ref, self.order)


@dataclass(frozen=True)
class Translation:
    sense_id: str
    target_lang: str
    text: str
    source: str
    kind: str = "gloss"  # gloss | equivalent | explanation
    note: str = ""

    @property
    def translation_id(self) -> str:
        return stable_id("tr", self.sense_id, self.target_lang, self.text)


@dataclass(frozen=True)
class Example:
    owner_id: str  # sense_id hoặc entry_id
    text: str
    source: str
    text_lang: str = "en"
    translation: str | None = None
    translation_lang: str | None = None
    source_ref: str = ""

    @property
    def example_id(self) -> str:
        return stable_id("ex", self.owner_id, self.text, self.translation)


@dataclass(frozen=True)
class Relation:
    from_id: str
    kind: str  # synonym | antonym | derivation | phrase | variant
    target: str  # từ (lemma) đích, hoặc id nếu là nội bộ nguồn
    source: str

    @property
    def relation_id(self) -> str:
        return stable_id("rel", self.from_id, self.kind, self.target, self.source)


@dataclass(frozen=True)
class Pronunciation:
    entry_id: str
    ipa: str
    variety: str  # en-US | en-GB | ""
    source: str

    @property
    def pron_id(self) -> str:
        return stable_id("pr", self.entry_id, self.ipa, self.variety, self.source)


@dataclass(frozen=True)
class SentencePair:
    """Cặp câu song ngữ — KHÔNG phải định nghĩa hay bản dịch từ."""

    source: str
    en: str
    vi: str
    en_ref: str
    vi_ref: str

    @property
    def pair_id(self) -> str:
        return stable_id("sp", self.source, self.en_ref, self.vi_ref)


@dataclass
class Issue:
    """Kết quả kiểm tra một bản ghi."""

    severity: str  # reject | review
    rule: str
    detail: str = ""


@dataclass
class Batch:
    """Các bản ghi một nguồn sinh ra (theo luồng, từng mục từ)."""

    entries: list[Entry] = field(default_factory=list)
    senses: list[Sense] = field(default_factory=list)
    translations: list[Translation] = field(default_factory=list)
    examples: list[Example] = field(default_factory=list)
    relations: list[Relation] = field(default_factory=list)
    pronunciations: list[Pronunciation] = field(default_factory=list)
    pairs: list[SentencePair] = field(default_factory=list)
