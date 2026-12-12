"""Tatoeba — cặp câu Anh–Việt.

Tệp: `eng-vie_links.tsv(.bz2)` (mã câu Anh, mã câu Việt), `vie_sentences.tsv`,
`eng_sentences.tsv` (mã, ngôn ngữ, câu). Tệp câu tiếng Anh rất lớn (~1,9 triệu
dòng) nên đọc theo luồng, chỉ giữ các câu có trong liên kết.
"""

from __future__ import annotations

import bz2
import io
from pathlib import Path
from typing import Iterator, TextIO

from ..model import Batch, SentencePair
from ..normalization import clean_text

BATCH_SIZE = 2000


def _open(path: Path) -> TextIO:
    if path.suffix == ".bz2":
        return io.TextIOWrapper(bz2.open(path, "rb"), encoding="utf-8")
    return path.open(encoding="utf-8")


def _find(files: dict[str, Path], prefix: str) -> Path:
    for name, path in files.items():
        if name.startswith(prefix):
            return path
    raise FileNotFoundError(prefix)


def parse(files: dict[str, Path], source: str) -> Iterator[Batch]:
    links: list[tuple[str, str]] = []
    with _open(_find(files, "eng-vie_links")) as f:
        for line in f:
            parts = line.rstrip("\n").split("\t")
            if len(parts) >= 2:
                links.append((parts[0], parts[1]))
    wanted_en = {en for en, _ in links}

    vi: dict[str, str] = {}
    with _open(_find(files, "vie_sentences")) as f:
        for line in f:
            parts = line.rstrip("\n").split("\t")
            if len(parts) >= 3:
                vi[parts[0]] = parts[2]

    en: dict[str, str] = {}
    with _open(_find(files, "eng_sentences")) as f:
        for line in f:
            sid, _, rest = line.partition("\t")
            if sid in wanted_en:
                parts = rest.rstrip("\n").split("\t", 1)
                if len(parts) == 2:
                    en[sid] = parts[1]

    batch = Batch()
    for en_id, vi_id in links:
        if en_id in en and vi_id in vi:
            batch.pairs.append(
                SentencePair(source, clean_text(en[en_id]), clean_text(vi[vi_id]), en_id, vi_id)
            )
            if len(batch.pairs) >= BATCH_SIZE:
                yield batch
                batch = Batch()
    if batch.pairs:
        yield batch
