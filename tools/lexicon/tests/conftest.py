"""Dữ liệu mẫu nhỏ, dựng lại đúng định dạng của từng nguồn thật."""

from __future__ import annotations

import bz2
import json
import zipfile
from pathlib import Path

import pytest

from lexicon.registry import Source, SourceFile

FVDP_SAMPLE = """﻿@bank /bæɳk/
*  danh từ
- bờ (sông, hồ, kênh, lạch, ruộng...)
=big banks of snow+ những đống tuyết lớn
- bờ (sông, hồ, kênh, lạch, ruộng...)
*  động từ
- đắp bờ (để ngăn)
!to bank on
- tin cậy vào

@bank
*  danh từ
- nhà ngân hàng

@negotiate /ni'gouʃieit/
*  động từ
- (thương nghiệp),  (chính trị) điều đình, đàm phán
=to negotiate a treaty+ đàm phán để ký một hiệp ước

@okay
*  tính từ
- okay

@broken
- Ã¡ hỏng mã hóa
"""

OEWN_ENTRIES = {
    "bank": {
        "n": {
            "pronunciation": [{"value": "bæŋk"}],
            "sense": [
                {"id": "bank%1:17:01::", "synset": "09213565-n"},
                {"id": "bank%1:14:00::", "synset": "08420278-n"},
            ],
        }
    },
    "colour": {"n": {"sense": [{"id": "colour%1:07:00::", "synset": "04956594-n"}]}},
    "good": {
        "a": {"sense": [{"id": "good%3:00:01::", "synset": "01123148-a", "antonym": ["bad%3:00:00::"]}]}
    },
}
OEWN_SYNSETS = {
    "09213565-n": {
        "definition": ["sloping land (especially the slope beside a body of water)"],
        "example": ["they pulled the canoe up on the bank"],
        "members": ["bank"],
        "partOfSpeech": "n",
    },
    "08420278-n": {
        "definition": ["a financial institution that accepts deposits"],
        "example": ["he cashed a check at the bank"],
        "members": ["bank", "depository financial institution"],
        "partOfSpeech": "n",
    },
    "04956594-n": {"definition": ["a visual attribute of things"], "members": ["colour", "color"], "partOfSpeech": "n"},
    "01123148-a": {"definition": ["having desirable or positive qualities"], "members": ["good"], "partOfSpeech": "a"},
}

TATOEBA_LINKS = "1\t101\n2\t102\n3\t103\n4\t104\n5\t105\n"
TATOEBA_EN = "1\teng\tI must go to sleep.\n2\teng\tWhat are you doing?\n3\teng\tHello\n4\teng\tWhat are you doing.\n5\teng\tThe bank is closed today.\n9\teng\tunused\n"
TATOEBA_VI = "101\tvie\tTôi phải đi ngủ.\n102\tvie\tBạn đang làm gì đây?\n103\tvie\tHello\n104\tvie\tBạn đang làm gì đây?\n105\tvie\tNgân hàng hôm nay đóng cửa.\n"

IPA_US = "bank\t/ˈbæŋk/\nnegotiate\t/nəˈɡoʊʃiˌeɪt/, /nɪˈɡoʊʃiˌeɪt/\ncolor\t/ˈkəɫɝ/\n"


@pytest.fixture
def fixtures(tmp_path: Path) -> dict[str, dict[str, Path]]:
    fvdp = tmp_path / "anhviet.txt"
    fvdp.write_text(FVDP_SAMPLE, encoding="utf-8")

    oewn = tmp_path / "oewn.zip"
    with zipfile.ZipFile(oewn, "w") as z:
        z.writestr("entries-b.json", json.dumps({"bank": OEWN_ENTRIES["bank"]}))
        z.writestr("entries-c.json", json.dumps({"colour": OEWN_ENTRIES["colour"]}))
        z.writestr("entries-g.json", json.dumps({"good": OEWN_ENTRIES["good"]}))
        z.writestr("noun.all.json", json.dumps({k: v for k, v in OEWN_SYNSETS.items() if k.endswith("-n")}))
        z.writestr("adj.all.json", json.dumps({k: v for k, v in OEWN_SYNSETS.items() if k.endswith("-a")}))
        z.writestr("frames.json", "{}")

    links = tmp_path / "eng-vie_links.tsv.bz2"
    links.write_bytes(bz2.compress(TATOEBA_LINKS.encode()))
    en = tmp_path / "eng_sentences.tsv"
    en.write_text(TATOEBA_EN, encoding="utf-8")
    vi = tmp_path / "vie_sentences.tsv.bz2"
    vi.write_bytes(bz2.compress(TATOEBA_VI.encode()))

    ipa = tmp_path / "en_US.txt"
    ipa.write_text(IPA_US, encoding="utf-8")
    return {
        "fvdp": {"anhviet109K.txt": fvdp},
        "oewn": {"english-wordnet-2025-json.zip": oewn},
        "tatoeba_en_vi": {
            "eng-vie_links.tsv.bz2": links,
            "vie_sentences.tsv.bz2": vi,
            "eng_sentences.tsv": en,
        },
        "ipadict_en_us": {"en_US.txt": ipa},
    }


def make_source(key: str, *, distributable: str = "yes", quality: str = "trusted_structured") -> Source:
    return Source(
        key=key,
        name=key,
        url=f"https://example.org/{key}",
        category="test",
        tier=1,
        status="implemented",
        distributable=distributable,
        license={"id": "TEST", "commercial_use": "yes", "redistribution": "yes", "attribution": key},
        quality_label=quality,
        files=(SourceFile(name="x", url="https://example.org/x"),),
    )


@pytest.fixture
def sources() -> dict[str, Source]:
    return {
        "oewn": make_source("oewn", quality="source_editorial"),
        "fvdp": make_source("fvdp", distributable="unresolved"),
        "tatoeba_en_vi": make_source("tatoeba_en_vi", quality="parallel_corpus_checked"),
        "ipadict_en_us": make_source("ipadict_en_us"),
    }
