"""Kiểm tra chất lượng: cấu trúc + ngôn ngữ.

Mỗi luật trả `Issue(severity, rule, detail)`:
- `reject`: hỏng chắc chắn (rỗng, hỏng mã hóa, hai vế câu giống hệt nhau).
- `review`: đáng ngờ — đưa vào hàng đợi xem xét, KHÔNG tự xóa.

Mọi ngưỡng nằm trong `Rules` để chỉnh và kiểm thử được.
"""

from __future__ import annotations

import re
from dataclasses import dataclass

from .model import Entry, Example, Issue, SentencePair, Sense, Translation
from .normalization import (
    has_mojibake,
    has_vietnamese_letters,
    looks_vietnamese,
    normalize_lemma,
    vietnamese_score,
)

VALID_LANGS = {"en", "vi"}


@dataclass(frozen=True)
class Rules:
    max_lemma_len: int = 80
    min_example_len: int = 3
    max_example_len: int = 400
    max_translation_len: int = 400
    # Tỉ lệ độ dài vi/en hợp lý của một cặp câu dịch.
    min_pair_ratio: float = 0.33
    max_pair_ratio: float = 3.5


DEFAULT_RULES = Rules()
_LETTER = re.compile(r"[A-Za-z]")


def check_entry(e: Entry, r: Rules = DEFAULT_RULES) -> list[Issue]:
    out: list[Issue] = []
    if not e.lemma.strip():
        out.append(Issue("reject", "empty_lemma"))
        return out
    if e.language not in VALID_LANGS:
        out.append(Issue("reject", "invalid_language", e.language))
    if has_mojibake(e.lemma):
        out.append(Issue("reject", "mojibake", e.lemma))
    if len(e.lemma) > r.max_lemma_len:
        out.append(Issue("review", "lemma_too_long", str(len(e.lemma))))
    if e.language == "en" and not _LETTER.search(e.lemma):
        out.append(Issue("review", "lemma_no_latin_letter", e.lemma))
    if e.language == "en" and has_vietnamese_letters(e.lemma):
        out.append(Issue("review", "lemma_looks_vietnamese", e.lemma))
    return out


def check_sense(s: Sense, r: Rules = DEFAULT_RULES) -> list[Issue]:
    out: list[Issue] = []
    if s.definition is not None:
        if not s.definition.strip():
            out.append(Issue("reject", "empty_definition"))
        elif has_mojibake(s.definition):
            out.append(Issue("reject", "mojibake", s.definition[:80]))
        if s.definition_lang not in VALID_LANGS:
            out.append(Issue("reject", "invalid_language", str(s.definition_lang)))
    return out


def check_translation(t: Translation, headword: str, r: Rules = DEFAULT_RULES) -> list[Issue]:
    out: list[Issue] = []
    text = t.text.strip()
    if not text:
        return [Issue("reject", "empty_translation")]
    if has_mojibake(text):
        out.append(Issue("reject", "mojibake", text[:80]))
    if len(text) > r.max_translation_len:
        out.append(Issue("review", "translation_too_long", str(len(text))))
    if normalize_lemma(text) == normalize_lemma(headword):
        # Có thể hợp lệ (tên riêng, từ mượn) — cần người xem.
        out.append(Issue("review", "translation_equals_headword", text))
    elif t.target_lang == "vi" and vietnamese_score(text) < 0.05 and len(text) > 3:
        out.append(Issue("review", "translation_not_vietnamese", text[:80]))
    return out


def check_example(x: Example, r: Rules = DEFAULT_RULES) -> list[Issue]:
    out: list[Issue] = []
    if len(x.text.strip()) < r.min_example_len:
        out.append(Issue("reject", "example_too_short", x.text))
    if has_mojibake(x.text) or (x.translation and has_mojibake(x.translation)):
        out.append(Issue("reject", "mojibake", x.text[:80]))
    if len(x.text) > r.max_example_len:
        out.append(Issue("review", "example_too_long", str(len(x.text))))
    if x.translation_lang == "vi" and x.translation and not looks_vietnamese(x.translation):
        # Ví dụ ngắn "a fine idea+ ý kiến hay" vẫn có dấu → hiếm khi vào đây.
        if len(x.translation) > 8:
            out.append(Issue("review", "example_translation_not_vietnamese", x.translation[:80]))
    return out


def check_pair(p: SentencePair, r: Rules = DEFAULT_RULES) -> list[Issue]:
    out: list[Issue] = []
    if not p.en or not p.vi:
        return [Issue("reject", "empty_side")]
    if has_mojibake(p.en) or has_mojibake(p.vi):
        out.append(Issue("reject", "mojibake"))
    if normalize_lemma(p.en) == normalize_lemma(p.vi):
        out.append(Issue("reject", "identical_sides", p.en[:80]))
        return out
    if not looks_vietnamese(p.vi):
        out.append(Issue("review", "vi_side_not_vietnamese", p.vi[:80]))
    if has_vietnamese_letters(p.en):
        out.append(Issue("review", "en_side_looks_vietnamese", p.en[:80]))
    ratio = len(p.vi) / max(1, len(p.en))
    if not (r.min_pair_ratio <= ratio <= r.max_pair_ratio):
        out.append(Issue("review", "length_ratio", f"{ratio:.2f}"))
    return out


def worst(issues: list[Issue]) -> str:
    """accepted | review | rejected."""
    if any(i.severity == "reject" for i in issues):
        return "rejected"
    if issues:
        return "review"
    return "accepted"
