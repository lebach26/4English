#!/usr/bin/env python3
"""Lấy IPA + audio URL cho các từ chưa có trong ipa_cache (qua curl).

Dùng curl thay urllib (dictionaryapi.dev chấp nhận curl ổn định hơn).
Có resume: chỉ gọi từ chưa cache. Lưu vào ipa_cache.json.
"""
from __future__ import annotations

import json, os, subprocess, sys, time
import urllib.parse
from concurrent.futures import ThreadPoolExecutor, as_completed

HERE = os.path.dirname(os.path.abspath(__file__))
IPA_CACHE = os.path.join(HERE, "ipa_cache.json")
JSON_IN = os.path.join(HERE, "vocabularies_full.json")
API = "https://api.dictionaryapi.dev/api/v2/entries/en/{w}"


def fetch(word, timeout=20):
    url = API.format(w=urllib.parse.quote(word))
    try:
        p = subprocess.run(["curl", "-s", "-m", str(timeout), "-A", "Mozilla/5.0", url],
                           capture_output=True, text=True)
        raw = json.loads(p.stdout)
        if not isinstance(raw, list) or not raw:
            return "404"
        ph, au = "", ""
        e = raw[0]
        ph = e.get("phonetic") or ""
        for x in e.get("phonetics", []):
            if not ph and x.get("text"): ph = x["text"]
            if not au and x.get("audio"): au = x["audio"]
        return {"phonetic": ph, "audio_url": au}
    except Exception:
        return None


def main():
    cache = json.load(open(IPA_CACHE, encoding="utf-8")) if os.path.isfile(IPA_CACHE) else {}
    words = [r["word"] for r in json.load(open(JSON_IN, encoding="utf-8"))]
    todo = [w for w in words if cache.get(w) is None]
    print(f"Cần lấy audio/IPA: {len(todo)}/{len(words)}")
    done = 0
    with ThreadPoolExecutor(max_workers=10) as pool:
        futs = {pool.submit(fetch, w): w for w in todo}
        for fut in as_completed(futs):
            w = futs[fut]
            try: res = fut.result()
            except Exception: res = None
            if res is not None:
                cache[w] = res
            done += 1
            if done % 200 == 0:
                json.dump(cache, open(IPA_CACHE, "w", encoding="utf-8"), ensure_ascii=False)
                print(f"  ...{done}/{len(todo)}")
    json.dump(cache, open(IPA_CACHE, "w", encoding="utf-8"), ensure_ascii=False)
    au = sum(1 for v in cache.values() if isinstance(v, dict) and v.get("audio_url"))
    print(f"Xong. Cache: {len(cache)} | có audio: {au}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
