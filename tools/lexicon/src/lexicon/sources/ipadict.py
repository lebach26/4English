"""ipa-dict — mỗi dòng `từ<TAB>/ipa/, /ipa2/`."""

from __future__ import annotations

from pathlib import Path
from typing import Iterator

from ..model import Batch, Entry, Pronunciation
from ..normalization import clean_text, normalize_lemma

BATCH_SIZE = 5000


def parse(files: dict[str, Path], source: str, *, variety: str) -> Iterator[Batch]:
    path = next(iter(files.values()))
    batch = Batch()
    with path.open(encoding="utf-8") as f:
        for line in f:
            word, _, ipas = line.rstrip("\n").partition("\t")
            word = clean_text(word)
            if not word or not ipas:
                continue
            entry = Entry("en", word, normalize_lemma(word), source, source_ref=word)
            batch.entries.append(entry)
            for ipa in ipas.split(","):
                ipa = clean_text(ipa)
                if ipa:
                    batch.pronunciations.append(Pronunciation(entry.entry_id, ipa, variety, source))
            if len(batch.entries) >= BATCH_SIZE:
                yield batch
                batch = Batch()
    if batch.entries:
        yield batch
