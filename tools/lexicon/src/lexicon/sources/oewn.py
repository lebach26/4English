"""Open English WordNet — bản phát hành JSON (english-wordnet-YYYY-json.zip).

Cấu trúc:
- `entries-*.json`: {lemma: {pos: {sense: [{id, synset, antonym?, derivation?…}],
  pronunciation?: [{value, variety?}]}}}
- `<pos>.<lexfile>.json`: {synset_id: {definition: [...], example: [...],
  members: [...], partOfSpeech}}

Mỗi (lemma, sense) → một `Sense` (định nghĩa tiếng Anh). Ví dụ của synset gắn
vào nghĩa. Thành viên khác của synset → `synonym`. Quan hệ sense-sense
(antonym, derivation) → từ đích lấy từ mã sense (phần trước dấu `%`).
"""

from __future__ import annotations

import json
import zipfile
from pathlib import Path
from typing import Iterator

from ..model import Batch, Entry, Example, Pronunciation, Relation, Sense
from ..normalization import clean_text, normalize_lemma

POS = {"n": "noun", "v": "verb", "a": "adjective", "s": "adjective", "r": "adverb"}
SENSE_RELATIONS = {"antonym": "antonym", "derivation": "derivation"}


def _sense_key_lemma(sense_key: str) -> str:
    return sense_key.split("%", 1)[0].replace("_", " ")


def parse(files: dict[str, Path], source: str) -> Iterator[Batch]:
    archive = next(iter(files.values()))
    with zipfile.ZipFile(archive) as z:
        names = z.namelist()
        synsets: dict[str, dict] = {}
        for name in names:
            if name.startswith("entries-") or not name.endswith(".json") or name == "frames.json":
                continue
            synsets.update(json.loads(z.read(name)))

        for name in sorted(n for n in names if n.startswith("entries-")):
            for lemma, by_pos in json.loads(z.read(name)).items():
                yield _entry_batch(source, lemma, by_pos, synsets)


def _entry_batch(source: str, lemma: str, by_pos: dict, synsets: dict[str, dict]) -> Batch:
    b = Batch()
    text = clean_text(lemma)
    entry = Entry("en", text, normalize_lemma(text), source, source_ref=lemma)
    b.entries.append(entry)
    order = 0
    seen_pron: set[tuple[str, str]] = set()
    for pos_code, data in by_pos.items():
        pos = POS.get(pos_code, pos_code)
        for p in data.get("pronunciation", []) or []:
            ipa = clean_text(p.get("value", ""))
            variety = p.get("variety", "") or ""
            if ipa and (ipa, variety) not in seen_pron:
                seen_pron.add((ipa, variety))
                b.pronunciations.append(Pronunciation(entry.entry_id, f"/{ipa}/", variety, source))
        for s in data.get("sense", []) or []:
            syn = synsets.get(s.get("synset", ""), {})
            definition = "; ".join(clean_text(d) for d in syn.get("definition", []) if d) or None
            sense = Sense(
                entry_id=entry.entry_id,
                source=source,
                source_ref=s.get("id", ""),
                order=order,
                pos=pos,
                definition=definition,
                definition_lang="en" if definition else None,
            )
            order += 1
            b.senses.append(sense)
            for ex in syn.get("example", []) or []:
                ex_text = clean_text(ex if isinstance(ex, str) else ex.get("text", ""))
                if ex_text:
                    b.examples.append(Example(sense.sense_id, ex_text, source, "en", source_ref=s.get("synset", "")))
            for member in syn.get("members", []) or []:
                if normalize_lemma(member) != entry.normalized_lemma:
                    b.relations.append(Relation(sense.sense_id, "synonym", clean_text(member), source))
            for field, kind in SENSE_RELATIONS.items():
                for target in s.get(field, []) or []:
                    b.relations.append(Relation(sense.sense_id, kind, _sense_key_lemma(target), source))
    return b
