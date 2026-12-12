#!/usr/bin/env python3
"""Parse từ điển Anh–Việt FVDP (anhviet109K.txt) thành dict tra cứu theo từ.

Nguồn: Free Vietnamese Dictionary Project (Hồ Ngọc Đức) — license GPL, nghĩa do
người biên tập. Phù hợp bản phi lợi nhuận; PHẢI ghi credit (xem màn About trong app).

Định dạng FVDP:
    @word /ipa/
    * loại từ
    - nghĩa 1
    =ví dụ+ dịch ví dụ
    - nghĩa 2
    @word tiếp theo ...

Trả về: dict[word] = {
    'phonetic': '/.../ ',
    'pos': 'danh từ' (loại từ đầu tiên),
    'meaning_vi': 'nghĩa 1; nghĩa 2; ...' (gộp vài nghĩa đầu),
    'example_en': 'ví dụ tiếng Anh đầu tiên (nếu có)',
}
"""

from __future__ import annotations

import re

# Map loại từ FVDP (tiếng Việt) -> nhãn tiếng Anh để thống nhất với phần còn lại.
POS_VI_TO_EN = {
    "danh từ": "noun",
    "động từ": "verb",
    "tính từ": "adjective",
    "phó từ": "adverb",
    "trạng từ": "adverb",
    "đại từ": "pronoun",
    "giới từ": "preposition",
    "liên từ": "conjunction",
    "mạo từ": "article",
    "thán từ": "interjection",
    "số từ": "numeral",
    "từ hạn định": "determiner",
}


def _pos_to_en(pos_vi: str) -> str:
    pos_vi = pos_vi.lower().strip()
    for key, en in POS_VI_TO_EN.items():
        if key in pos_vi:
            return en
    return pos_vi  # giữ nguyên nếu không map được


def parse_fvdp(path: str, max_meanings: int = 3) -> dict:
    entries: dict[str, dict] = {}
    cur_word = None
    cur = None

    def flush():
        nonlocal cur_word, cur
        if cur_word and cur:
            # Gộp nghĩa, lấy tối đa max_meanings nghĩa đầu.
            meanings = cur["_meanings"][:max_meanings]
            cur["meaning_vi"] = "; ".join(m for m in meanings if m)
            del cur["_meanings"]
            # Chỉ lưu nếu có nghĩa.
            if cur["meaning_vi"]:
                entries[cur_word] = cur
        cur_word, cur = None, None

    with open(path, encoding="utf-8", errors="ignore") as f:
        for raw in f:
            line = raw.rstrip("\n")
            if not line.strip():
                continue

            if line.startswith("@"):
                flush()
                # @word /ipa/
                body = line[1:]
                m = re.match(r"^(.*?)\s*/([^/]*)/\s*$", body)
                if m:
                    word = m.group(1).strip().lower()
                    phonetic = "/" + m.group(2).strip() + "/"
                else:
                    word = body.strip().lower()
                    phonetic = ""
                cur_word = word
                cur = {
                    "phonetic": phonetic,
                    "pos": "",
                    "example_en": "",
                    "_meanings": [],
                }
            elif cur is None:
                continue
            elif line.startswith("*"):
                # loại từ
                pos_vi = line[1:].strip().strip(",").strip()
                if not cur["pos"] and pos_vi:
                    cur["pos"] = _pos_to_en(pos_vi)
            elif line.startswith("-"):
                meaning = line[1:].strip()
                if meaning:
                    cur["_meanings"].append(meaning)
            elif line.startswith("="):
                # =ví dụ+ dịch  -> lấy phần trước dấu '+' làm ví dụ tiếng Anh
                if not cur["example_en"]:
                    ex = line[1:]
                    if "+" in ex:
                        ex = ex.split("+", 1)[0]
                    ex = ex.strip().replace("_", " ")
                    if ex:
                        cur["example_en"] = ex
    flush()
    return entries


if __name__ == "__main__":
    import sys
    d = parse_fvdp(sys.argv[1] if len(sys.argv) > 1 else "anhviet109K.txt")
    print("parsed entries:", len(d))
    for w in ["i", "a", "good", "run", "happy", "she", "the", "benevolent"]:
        e = d.get(w)
        print(f"\n{w}: {e}")
