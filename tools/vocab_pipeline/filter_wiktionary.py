#!/usr/bin/env python3
"""Lọc dump Wiktionary (kaikki JSONL) STREAMING từ stdin.

Chỉ giữ các từ nằm trong headwords.json. Với mỗi từ, trích:
  - definition_en: gloss đầu tiên (ưu tiên nghĩa phổ thông, bỏ gloss có tag
    vùng miền/archaic/obsolete nếu còn gloss khác).
  - example: ví dụ dạng 'example' (bỏ 'quotation' trích dẫn dài).
  - meaning_vi_wik: các bản dịch tiếng Việt (từ translations).
  - synonyms: từ đồng nghĩa.
  - pos.

Chỉ lấy mục tiếng Anh (file English nên mặc định). Gom theo từ: ưu tiên pos
noun > verb > adjective; nếu từ xuất hiện nhiều lần, giữ bản có gloss tốt nhất.

Không lưu nguyên 3.3GB — đọc dòng rồi bỏ, chỉ tích luỹ kết quả nhỏ.

Dùng: curl -s <dump> | python3 filter_wiktionary.py
Ghi ra: wiktionary_extract.json
"""
from __future__ import annotations

import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
HEADWORDS = os.path.join(HERE, "headwords.json")
OUT = os.path.join(HERE, "wiktionary_extract.json")

POS_RANK = {"noun": 0, "verb": 1, "adj": 2, "adjective": 2, "adv": 3,
            "adverb": 3, "pron": 4, "prep": 5, "conj": 6, "det": 7,
            "article": 7, "num": 8, "intj": 9}
import re as _re

# tag khiến gloss kém phổ thông (ưu tiên gloss KHÔNG có tag này)
BAD_TAGS = {"obsolete", "archaic", "dated", "rare", "dialectal",
            "informal", "slang", "vulgar", "offensive", "name", "surname"}

# gloss KHÔNG phải nghĩa thật: tên riêng, viết tắt, dạng thay thế... -> bỏ qua.
JUNK_GLOSS = _re.compile(
    r"^(a |an |the )?("
    r"surname|male given name|female given name|given name|diminutive of|"
    r"a nickname|nickname|initialism of|abbreviation of|acronym of|"
    r"alternative (form|spelling) of|obsolete (form|spelling) of|"
    r"alternative letter-case form of|misspelling of|eye dialect of|"
    r"clipping of|contraction of|short for|plural of|"
    r"inflection of|past tense of|past participle of|"
    r"a place|a city|a town|a village|a river|a mountain|a county|"
    r"a state|a country|a hamlet|an unincorporated"
    r")\b", _re.IGNORECASE)


def _is_junk(gloss, tags):
    if tags & {"name", "surname", "given-name"}:
        return True
    return bool(JUNK_GLOSS.match(gloss.strip()))


def pick_gloss(senses):
    """Chọn gloss NGHĨA THẬT phổ thông nhất + ví dụ.

    Bỏ qua gloss là tên riêng/viết tắt/dạng thay thế (surname, initialism,
    alternative form...) — những thứ không phải "nghĩa" cho người học.
    """
    plain, tagged, junk = [], [], []
    for s in senses:
        gl = s.get("glosses") or []
        if not gl:
            continue
        gloss = gl[0].strip()
        if not gloss:
            continue
        tags = set(t.lower() for t in (s.get("tags") or []))
        ex = ""
        for e in (s.get("examples") or []):
            if e.get("type") == "example" and e.get("text"):
                ex = e["text"].strip()
                break
        rec = (gloss, ex)
        if _is_junk(gloss, tags):
            junk.append(rec)
        elif tags & BAD_TAGS:
            tagged.append(rec)
        else:
            plain.append(rec)
    # Ưu tiên: nghĩa thật phổ thông > nghĩa thật có tag > (cuối cùng) junk.
    chosen = plain or tagged or junk
    if not chosen:
        return "", ""
    for g, e in chosen:
        if e:
            return g, e
    return chosen[0][0], ""


def main():
    headwords = set(json.load(open(HEADWORDS)))
    result = {}
    processed = 0
    kept = 0
    for line in sys.stdin:
        processed += 1
        if processed % 500000 == 0:
            sys.stderr.write("  ...đã quét %d dòng, giữ %d\n" % (processed, kept))
            sys.stderr.flush()
        line = line.strip()
        if not line:
            continue
        try:
            d = json.loads(line)
        except Exception:
            continue
        w = (d.get("word") or "").lower()
        if w not in headwords:
            continue
        if d.get("lang_code") not in (None, "en"):
            continue
        pos = d.get("pos") or ""
        gloss, example = pick_gloss(d.get("senses") or [])
        if not gloss:
            continue
        # bản dịch tiếng Việt
        vi = []
        for t in (d.get("translations") or []):
            if t.get("lang_code") == "vi" and t.get("word"):
                wv = t["word"].strip()
                if wv and wv not in vi:
                    vi.append(wv)
        # đồng nghĩa
        syn = []
        for s in (d.get("synonyms") or []):
            sw = (s.get("word") or "").strip()
            if sw and sw not in syn:
                syn.append(sw)

        rec = {
            "pos": pos,
            "definition_en": gloss,
            "example": example,
            "meaning_vi_wik": "; ".join(vi[:4]),
            "synonyms": ", ".join(syn[:6]),
        }
        # Gom theo từ nhưng GIỮ MỌI POS (dict pos -> rec) để build chọn đúng
        # từ loại. 'order' ghi lại thứ tự pos xuất hiện (Wiktionary xếp nghĩa
        # phổ thông trước), dùng làm pos mặc định khi không có pos chuẩn.
        entry = result.get(w)
        if entry is None:
            result[w] = {"by_pos": {pos: rec}, "order": [pos]}
            kept += 1
        else:
            if pos not in entry["by_pos"]:
                entry["by_pos"][pos] = rec
                entry["order"].append(pos)
            elif example and not entry["by_pos"][pos]["example"]:
                entry["by_pos"][pos] = rec

    json.dump(result, open(OUT, "w", encoding="utf-8"), ensure_ascii=False)
    sys.stderr.write("Xong. Quét %d dòng. Giữ %d từ. -> %s\n" % (processed, len(result), OUT))


if __name__ == "__main__":
    main()
