"""Free Vietnamese Dictionary Project — tệp Anh–Việt dạng văn bản (anhviet109K).

Định dạng:

    @word /ipa/
    *  loại từ
    - nghĩa tiếng Việt
    =ví dụ tiếng Anh+ dịch ví dụ
    !thành ngữ hoặc cụm động từ
    - nghĩa của thành ngữ

- Một từ có thể có nhiều khối `@word` (từ đồng hình, mục chuyên ngành): mỗi
  khối giữ nghĩa riêng, theo thứ tự xuất hiện.
- Thành ngữ / cụm sau `!` thành MỤC TỪ RIÊNG (giữ nguyên cụm, không tách), nối
  với từ chính bằng quan hệ `phrase`.
- Nhãn ở đầu nghĩa — "(thương nghiệp)", "(từ Mỹ,nghĩa Mỹ)" — tách thành `labels`.
"""

from __future__ import annotations

import re
from pathlib import Path
from typing import Iterator

from ..model import Batch, Entry, Example, Pronunciation, Relation, Sense, Translation
from ..normalization import clean_text, normalize_lemma

_HEAD = re.compile(r"^@([^/]+?)\s*(/[^/]*/)?\s*$")
# "xem X" (kể cả "xem thêm X", "như X" thì không): tham chiếu chéo.
_SEE = re.compile(r"^xem(?: thêm)?\s+([A-Za-z][A-Za-z\s\-']*)$")
_LEADING_TAG = re.compile(r"^\(\(?([^()]*(?:\([^()]*\))?[^()]*)\)\)?\s*,?\s*")

POS_VI = [
    ("ngoại động từ", "verb"),
    ("nội động từ", "verb"),
    ("động từ", "verb"),
    ("tính từ", "adjective"),
    ("phó từ", "adverb"),
    ("trạng từ", "adverb"),
    ("danh từ", "noun"),
    ("giới từ", "preposition"),
    ("liên từ", "conjunction"),
    ("đại từ", "pronoun"),
    ("thán từ", "interjection"),
    ("mạo từ", "article"),
    ("viết tắt", "abbreviation"),
]


def pos_of(label: str) -> str:
    s = label.lower()
    for vi, en in POS_VI:
        if vi in s:
            return en
    return ""


def split_tags(text: str) -> tuple[str, tuple[str, ...]]:
    tags: list[str] = []
    rest = text
    while True:
        m = _LEADING_TAG.match(rest)
        if not m:
            break
        tag = m.group(1).strip()
        if tag:
            tags.append(tag)
        rest = rest[m.end():].lstrip()
    rest = clean_text(rest)
    if not rest:
        return clean_text(text), ()
    return rest, tuple(tags)


class _Block:
    """Một khối `@word` (hoặc một thành ngữ `!…` bên trong khối)."""

    def __init__(self, source: str, lemma: str, ref: str, ipa: str | None) -> None:
        self.source = source
        text = clean_text(lemma)
        self.entry = Entry("en", text, normalize_lemma(text), source, source_ref=ref)
        self.ipa = ipa
        self.pos = ""
        self.senses: list[Sense] = []
        self.translations: list[Translation] = []
        self.examples: list[Example] = []
        self.order = 0
        self.current: Sense | None = None
        self.see_also: list[str] = []

    def add_sense(self, raw: str) -> None:
        text, tags = split_tags(raw)
        # "- xem paint": tham chiếu chéo tới mục khác, KHÔNG phải bản dịch.
        see = _SEE.match(text)
        if see:
            self.see_also.append(clean_text(see.group(1)))
            return
        sense = Sense(
            entry_id=self.entry.entry_id,
            source=self.source,
            source_ref=f"{self.entry.source_ref}#{self.order}",
            order=self.order,
            pos=self.pos,
            labels=tags,
        )
        self.order += 1
        self.senses.append(sense)
        self.translations.append(Translation(sense.sense_id, "vi", text, self.source))
        self.current = sense

    def add_example(self, raw: str) -> None:
        if self.current is None:
            return
        en, _, vi = raw.partition("+")
        en, vi = clean_text(en), clean_text(vi)
        if en:
            self.examples.append(
                Example(self.current.sense_id, en, self.source, "en", vi or None, "vi" if vi else None)
            )

    def emit(self, b: Batch) -> None:
        if not self.senses and not self.see_also:
            return
        b.entries.append(self.entry)
        b.senses.extend(self.senses)
        b.translations.extend(self.translations)
        b.examples.extend(self.examples)
        for target in self.see_also:
            b.relations.append(Relation(self.entry.entry_id, "see", target, self.source))
        if self.ipa:
            b.pronunciations.append(Pronunciation(self.entry.entry_id, self.ipa, "", self.source))


def parse(files: dict[str, Path], source: str) -> Iterator[Batch]:
    path = next(iter(files.values()))
    block_no = 0
    head: _Block | None = None
    idiom: _Block | None = None
    batch = Batch()

    def flush() -> Batch:
        nonlocal batch, head, idiom
        out = batch
        if idiom is not None:
            idiom.emit(out)
            if head is not None and idiom.senses:
                out.relations.append(
                    Relation(head.entry.entry_id, "phrase", idiom.entry.lemma, source)
                )
        if head is not None:
            head.emit(out)
        batch, head, idiom = Batch(), None, None
        return out

    def close_idiom() -> None:
        nonlocal idiom
        if idiom is not None:
            idiom.emit(batch)
            if head is not None and idiom.senses:
                batch.relations.append(Relation(head.entry.entry_id, "phrase", idiom.entry.lemma, source))
            idiom = None

    with path.open(encoding="utf-8-sig") as f:
        for raw in f:
            line = raw.rstrip("\r\n")
            if not line.strip():
                continue
            c = line[0]
            if c == "@":
                if head is not None:
                    yield flush()
                m = _HEAD.match(line)
                if not m:
                    continue
                block_no += 1
                head = _Block(source, m.group(1), f"{m.group(1).strip()}@{block_no}", m.group(2))
            elif head is None:
                continue
            elif c == "*":
                close_idiom()
                head.pos = pos_of(line[1:].strip())
                head.current = None
            elif c == "!":
                close_idiom()
                phrase = clean_text(line[1:])
                if phrase:
                    idiom = _Block(source, phrase, f"{head.entry.source_ref}!{phrase}", None)
                    idiom.pos = "phrase"
            elif c == "-":
                (idiom or head).add_sense(line[1:].strip())
            elif c == "=":
                (idiom or head).add_example(line[1:])
    if head is not None:
        yield flush()
