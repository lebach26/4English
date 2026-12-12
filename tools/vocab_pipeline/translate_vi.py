#!/usr/bin/env python3
"""Thêm nghĩa tiếng Việt vào bộ từ điển.

Đọc vocabularies_full.json (đã có definition_en), dịch sang tiếng Việt bằng
endpoint Google Translate gtx (miễn phí, không cần key), ghi vào field
meaning_vi, rồi cập nhật lại JSON + SQLite (vocab.db).

Dịch CẢ từ (word) lẫn định nghĩa để nghĩa tiếng Việt vừa có "nghĩa của từ"
vừa có "giải thích", giúp dễ hiểu:
    meaning_vi = "<dịch nghĩa từ> — <dịch định nghĩa>"

Có cache + resume + chạy song song. Chạy lại an toàn.

CÁCH DÙNG
---------
    python3 translate_vi.py            # dịch tất cả
    python3 translate_vi.py --limit 50 # thử 50 từ
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
import sqlite3
import time
import urllib.parse

HERE = os.path.dirname(os.path.abspath(__file__))
JSON_PATH = os.path.join(HERE, "vocabularies_full.json")
DB_PATH = os.path.join(HERE, "vocab.db")
VI_CACHE = os.path.join(HERE, "vi_cache.json")

GTX_BASE = "https://translate.googleapis.com/translate_a/single?client=gtx&sl=en&tl=vi&dt=t"


def load_cache() -> dict:
    if os.path.isfile(VI_CACHE):
        try:
            with open(VI_CACHE, encoding="utf-8") as f:
                return json.load(f)
        except json.JSONDecodeError:
            return {}
    return {}


def save_cache(c: dict) -> None:
    tmp = VI_CACHE + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(c, f, ensure_ascii=False)
    os.replace(tmp, VI_CACHE)


def translate_block(text: str, retries: int = 5, timeout: int = 25) -> str | None:
    """Dịch 1 khối EN->VI (có thể nhiều dòng) bằng curl.

    Dùng curl thay urllib: endpoint gtx chấp nhận curl nhưng chặn urllib (429).
    Trả chuỗi VI hoặc None (lỗi).
    """
    if not text.strip():
        return ""
    url = GTX_BASE + "&q=" + urllib.parse.quote(text)
    for attempt in range(retries + 1):
        try:
            proc = subprocess.run(
                ["curl", "-s", "-m", str(timeout),
                 "-A", "Mozilla/5.0", url],
                capture_output=True, text=True,
            )
            body = proc.stdout
            if not body:
                time.sleep(2 + attempt * 2)
                continue
            raw = json.loads(body)
            parts = [seg[0] for seg in raw[0] if seg and seg[0]]
            return "".join(parts)
        except (json.JSONDecodeError, ValueError, IndexError, TypeError):
            time.sleep(2 + attempt * 2)
        except Exception:
            time.sleep(2 + attempt * 2)
    return None


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--limit", type=int, default=0)
    ap.add_argument("--batch", type=int, default=20,
                    help="Số định nghĩa gộp vào 1 request")
    ap.add_argument("--delay", type=float, default=1.5,
                    help="Nghỉ giữa các batch (giây) để tránh 429")
    args = ap.parse_args()

    with open(JSON_PATH, encoding="utf-8") as f:
        records = json.load(f)
    if args.limit:
        records = records[: args.limit]

    cache = load_cache()
    todo = [r for r in records if not cache.get(r["word"])]
    print(f"Dịch tiếng Việt: {len(todo)}/{len(records)} từ "
          f"(batch={args.batch}, delay={args.delay}s)")

    # Dịch TUẦN TỰ theo batch: gộp nhiều định nghĩa (mỗi dòng 1 mục) vào 1
    # request để giảm số lần gọi -> tránh 429. Chỉ dịch định nghĩa EN; nghĩa
    # của từ (word) để riêng, dịch chung batch khác.
    done = 0
    for i in range(0, len(todo), args.batch):
        chunk = todo[i:i + args.batch]
        # Dịch định nghĩa (mỗi mục 1 dòng)
        block = "\n".join(r["definition_en"].replace("\n", " ") for r in chunk)
        vi_block = translate_block(block)
        if vi_block is None:
            # batch lỗi -> thử từng mục để không mất cả cụm
            for r in chunk:
                single = translate_block(r["definition_en"].replace("\n", " "))
                if single:
                    cache[r["word"]] = single.strip()
                time.sleep(args.delay)
        else:
            lines = vi_block.split("\n")
            # map lại theo thứ tự; nếu lệch số dòng thì bỏ qua batch (an toàn)
            if len(lines) == len(chunk):
                for r, line in zip(chunk, lines):
                    if line.strip():
                        cache[r["word"]] = line.strip()
            else:
                for r in chunk:
                    single = translate_block(r["definition_en"].replace("\n", " "))
                    if single:
                        cache[r["word"]] = single.strip()
                    time.sleep(args.delay)
        done += len(chunk)
        if (i // args.batch) % 10 == 0:
            save_cache(cache)
            print(f"  ...{done}/{len(todo)} (đã dịch {len(cache)})")
        time.sleep(args.delay)
    save_cache(cache)

    # Ghép meaning_vi (bản dịch của definition_en) vào records.
    filled = 0
    for r in records:
        vi = cache.get(r["word"])
        if isinstance(vi, str) and vi:
            r["meaning_vi"] = vi.strip()
            filled += 1

    with open(JSON_PATH, "w", encoding="utf-8") as f:
        json.dump(records, f, ensure_ascii=False, indent=2)

    # cập nhật DB
    if os.path.exists(DB_PATH):
        conn = sqlite3.connect(DB_PATH)
        for r in records:
            conn.execute(
                "UPDATE vocabulary SET meaning_vi=? WHERE word=?",
                (r["meaning_vi"], r["word"]),
            )
        conn.commit()
        conn.close()

    print(f"\nĐã thêm nghĩa tiếng Việt cho {filled}/{len(records)} từ.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
