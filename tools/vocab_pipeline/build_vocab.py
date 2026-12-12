#!/usr/bin/env python3
"""Sinh bộ từ điển offline — bản NÂNG CẤP.

Nguồn & ưu tiên:
  - meaning_vi: manual_overrides > FVDP (đã LÀM SẠCH: bỏ nhãn chuyên ngành, gọn
    còn tối đa 3 nghĩa phổ thông đầu).
  - phonetic:   FVDP > ipa_cache (Free Dictionary API).
  - audio_url:  ipa_cache.
  - definition_en: manual_overrides > WordNet (synset phổ biến nhất).
  - example:    FVDP > WordNet.
  - part_of_speech: manual_overrides > Oxford5k > FVDP > WordNet.
  - cefr:       Oxford5k (A1..C1).
  - synonyms:   WordNet (từ synset đầu, cùng nghĩa).
  - verb_forms: bảng động từ bất quy tắc (V2/V3) nếu là động từ bất quy tắc.
  - topic:      keyword mapping offline.

Danh sách từ: hợp nhất Oxford 3000 (oxford_flat.txt) + Oxford 5000 (oxford5k.csv)
=> làm dày lên ~5000 từ. Chỉ giữ từ có nghĩa tiếng Việt.
"""

from __future__ import annotations

import argparse
import csv
import json
import os
import re
import sqlite3
import sys
from collections import Counter

import wn

from fvdp_parser import parse_fvdp
from manual_overrides import MANUAL_OVERRIDES
from irregular_verbs import IRREGULAR_VERBS

HERE = os.path.dirname(os.path.abspath(__file__))
IPA_CACHE = os.path.join(HERE, "ipa_cache.json")
FVDP_PATH = os.path.join(HERE, "anhviet109K.txt")
OXFORD5K = os.path.join(HERE, "oxford5k.csv")
OXFORD3K = os.path.join(HERE, "oxford_flat.txt")
WIKTIONARY = os.path.join(HERE, "wiktionary_extract.json")
DB_PATH = os.path.join(HERE, "vocab.db")
JSON_OUT = os.path.join(HERE, "vocabularies_full.json")

# Chuẩn hoá nhãn pos của Wiktionary về cùng hệ với phần còn lại.
WIK_POS = {"adj": "adjective", "adv": "adverb", "pron": "pronoun",
           "prep": "preposition", "conj": "conjunction", "det": "determiner",
           "num": "numeral", "intj": "interjection", "name": "noun",
           "article": "article"}

WN_LEXICON = "oewn:2024"
POS_MAP = {"n": "noun", "v": "verb", "a": "adjective", "s": "adjective", "r": "adverb"}
VALID_POS = {"noun", "verb", "adjective", "adverb", "pronoun", "preposition",
             "conjunction", "article", "interjection", "numeral", "determiner"}

# Nhãn chuyên ngành / ký hiệu cần loại khỏi nghĩa VI để dễ học.
JUNK_TAG_RE = re.compile(
    r"\(\s*(tech|vật lí|vật lý|toán|toán học|hoá|hóa|hoá học|y học|y khoa|"
    r"kỹ thuật|kĩ thuật|thiên văn|đường sắt|quân sự|ngành \w+|kinh tế|sinh vật|"
    r"sinh học|địa lý|địa lí|pháp lý|pháp lí|điện|điện học|hàng hải|hàng không|"
    r"thể thao|âm nhạc|logic|triết|giải phẫu|thực vật|động vật|khoáng vật|"
    r"thương nghiệp|từ cổ|từ hiếm|thông tục|từ lóng|nghĩa bóng|đùa cợt)\s*\)",
    re.IGNORECASE)
PAREN_MARK_RE = re.compile(r"\(\s*[dtđ]\s*\)")  # (d) (t) (đ)


def clean_meaning(text: str, max_senses: int = 3) -> str:
    """Làm sạch nghĩa VI: bỏ nhãn chuyên ngành, (d)/(t)/(đ), rút gọn số nghĩa."""
    if not text:
        return ""
    text = JUNK_TAG_RE.sub("", text)
    text = PAREN_MARK_RE.sub("", text)
    text = text.replace("((", "(").replace("))", ")")
    # Bỏ ngoặc rỗng còn sót "()" và khoảng trắng thừa quanh dấu câu.
    text = re.sub(r"\(\s*\)", "", text)
    text = re.sub(r"\s+([;,.])", r"\1", text)
    text = re.sub(r"\s{2,}", " ", text).strip(" ;,")
    # Tách theo ';' lấy tối đa max_senses nghĩa, bỏ nghĩa rỗng.
    senses = [s.strip() for s in text.split(";") if s.strip()]
    return "; ".join(senses[:max_senses])


TOPIC_KEYWORDS = [
    ("Technology", ["computer", "software", "hardware", "internet", "network", "data", "digital", "program", "code", "device", "machine", "electronic", "online", "website", "system", "download", "screen", "mobile", "phone", "robot", "technology", "technical", "signal", "circuit"]),
    ("Business", ["business", "company", "market", "money", "finance", "bank", "invest", "profit", "trade", "economy", "economic", "price", "cost", "sell", "customer", "product", "manage", "manager", "office", "contract", "budget", "tax", "sale", "account", "salary", "employ", "industry"]),
    ("Sport", ["sport", "athletic", "player", "team", "ball", "race", "swim", "football", "match", "score", "coach", "gym", "exercise", "athlete", "compete", "championship", "fitness", "tournament", "stadium"]),
    ("Entertainment", ["movie", "film", "music", "song", "dance", "actor", "theatre", "theater", "concert", "paint", "novel", "television", "radio", "comedy", "drama", "celebrity", "perform", "stage", "audience"]),
    ("Health", ["health", "doctor", "medicine", "medical", "hospital", "disease", "patient", "nurse", "treatment", "drug", "cure", "blood", "heart", "brain", "illness", "injury", "diet", "mental", "therapy"]),
    ("Education", ["school", "student", "teacher", "learn", "study", "education", "class", "lesson", "university", "college", "exam", "degree", "knowledge", "research", "science", "subject", "academic"]),
    ("Travel", ["travel", "trip", "journey", "flight", "airport", "hotel", "tourist", "country", "road", "train", "ticket", "passport", "vacation", "holiday", "destination", "abroad", "voyage", "luggage"]),
    ("Nature", ["nature", "animal", "plant", "tree", "flower", "river", "mountain", "sea", "ocean", "weather", "forest", "earth", "environment", "climate", "wildlife", "insect", "bird", "mammal"]),
    ("Food", ["food", "eat", "drink", "cook", "meal", "restaurant", "kitchen", "fruit", "vegetable", "meat", "bread", "rice", "coffee", "sugar", "taste", "recipe", "dinner", "beverage", "cuisine"]),
    ("Family", ["family", "parent", "child", "mother", "father", "son", "daughter", "brother", "sister", "baby", "marriage", "wedding", "relative", "husband", "wife", "household", "sibling"]),
]
DEFAULT_TOPIC = "General"


def assign_topic(word, text):
    hay = f" {word} {text} ".lower()
    for topic, kws in TOPIC_KEYWORDS:
        for kw in kws:
            if kw == word.lower() or f" {kw}" in hay:
                return topic
    return DEFAULT_TOPIC


def wn_def_and_synonyms(wnet, word):
    """(definition_en, example, pos, synonyms[]) từ WordNet — synset đầu."""
    synsets = wnet.synsets(word)
    if not synsets:
        return "", "", "", []
    s = synsets[0]
    ex = s.examples()
    syns = []
    for lemma in s.lemmas():
        l = lemma.replace("_", " ")
        if l.lower() != word.lower() and l not in syns:
            syns.append(l)
    return (s.definition() or "").strip(), (ex[0].strip() if ex else ""), POS_MAP.get(s.pos, ""), syns[:6]


def load_wordlist(fvdp=None, include_all_fvdp=False):
    """Hợp nhất Oxford 3000 + 5000 (+ toàn bộ FVDP nếu include_all_fvdp).

    Oxford đứng trước (ưu tiên + có CEFR). FVDP bổ sung để mở rộng tối đa.
    Chỉ nhận từ đơn (chữ cái, có thể kèm '-'), bỏ cụm nhiều từ.
    """
    words = []
    seen = set()
    cefr = {}
    pos_ox = {}

    def ok(w):
        return w and re.fullmatch(r"[a-z][a-z'-]*", w) is not None

    # Oxford 5k (có CEFR + pos)
    if os.path.isfile(OXFORD5K):
        for row in csv.DictReader(open(OXFORD5K, encoding="utf-8")):
            w = row["word"].strip().lower()
            if not ok(w):
                continue
            if w not in seen:
                seen.add(w); words.append(w)
            cefr[w] = (row.get("level") or "").upper()
            p = (row.get("pos") or "").strip()
            if "article" in p: p = "article"
            elif "number" in p: p = "numeral"
            elif "exclamation" in p: p = "interjection"
            pos_ox[w] = p if p in VALID_POS else ""
    # Oxford 3k
    if os.path.isfile(OXFORD3K):
        for line in open(OXFORD3K, encoding="utf-8"):
            w = line.strip().lstrip("\ufeff").lower()
            if ok(w) and w not in seen:
                seen.add(w); words.append(w)

    # Toàn bộ FVDP (mở rộng tối đa). Ưu tiên từ có IPA để chất lượng cao hơn.
    if include_all_fvdp and fvdp:
        extra_ipa = []
        extra_noipa = []
        for w, e in fvdp.items():
            if not ok(w) or w in seen:
                continue
            seen.add(w)
            (extra_ipa if e.get("phonetic") else extra_noipa).append(w)
        extra_ipa.sort(); extra_noipa.sort()
        words.extend(extra_ipa)
        words.extend(extra_noipa)

    return words, cefr, pos_ox


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--limit", type=int, default=0)
    ap.add_argument("--all-fvdp", action="store_true",
                    help="Mở rộng tối đa: thêm toàn bộ từ đơn trong FVDP")
    args = ap.parse_args()

    fvdp = parse_fvdp(FVDP_PATH)
    print(f"FVDP: {len(fvdp)} mục")

    wik = {}
    if os.path.isfile(WIKTIONARY):
        wik = json.load(open(WIKTIONARY, encoding="utf-8"))
        print(f"Wiktionary: {len(wik)} mục")

    words, cefr_map, pos_ox = load_wordlist(
        fvdp=fvdp, include_all_fvdp=args.all_fvdp)
    if args.limit:
        words = words[: args.limit]
    print(f"Danh sách hợp nhất: {len(words)} từ")

    wnet = wn.Wordnet(WN_LEXICON)
    ipa_cache = json.load(open(IPA_CACHE, encoding="utf-8")) if os.path.isfile(IPA_CACHE) else {}

    records = []
    no_vi = []
    for w in words:
        ov = MANUAL_OVERRIDES.get(w)
        fv = fvdp.get(w)

        # Nghĩa tiếng Việt (bắt buộc)
        if ov:
            meaning_vi = ov[1]
        elif fv and fv.get("meaning_vi"):
            meaning_vi = clean_meaning(fv["meaning_vi"])
        else:
            no_vi.append(w); continue
        if not meaning_vi:
            no_vi.append(w); continue

        def_en, ex_wn, pos_wn, syn_wn = wn_def_and_synonyms(wnet, w)

        # Wiktionary: entry = {by_pos: {pos: rec}, order: [pos,...]}
        wk_entry = wik.get(w)
        wk_by_pos = {}
        wk_order = []
        if wk_entry:
            # Duyệt theo thứ tự gốc; pos map trùng (vd 'name'->'noun') KHÔNG
            # ghi đè bản đã có (giữ nghĩa thật 'noun', bỏ 'name'=surname).
            for p in wk_entry["order"]:
                mp = WIK_POS.get(p, p)
                if mp not in wk_by_pos:
                    wk_by_pos[mp] = wk_entry["by_pos"][p]
                    wk_order.append(mp)

        # Loại từ CHUẨN: override > Oxford > FVDP > Wiktionary(nghĩa đầu) > WordNet.
        fv_pos = fv.get("pos") if fv else ""
        if fv_pos not in VALID_POS:
            fv_pos = ""
        wk_first_pos = next((p for p in wk_order if p in VALID_POS), "")
        pos = (ov[0] if ov else "") or pos_ox.get(w, "") or fv_pos \
            or wk_first_pos or pos_wn

        # Chọn record Wiktionary KHỚP pos chuẩn; nếu không có, dùng nghĩa đầu.
        wk_rec = wk_by_pos.get(pos)
        if wk_rec is None and wk_order:
            wk_rec = wk_by_pos.get(wk_order[0])

        # ĐỊNH NGHĨA EN (Eng-Eng): override > Wiktionary(khớp pos) > WordNet > Wiktionary(bất kỳ).
        if ov and ov[2]:
            definition_en = ov[2]
        elif pos in wk_by_pos:
            definition_en = wk_by_pos[pos]["definition_en"]
        elif def_en:
            definition_en = def_en
        elif wk_rec:
            definition_en = wk_rec["definition_en"]
        else:
            definition_en = ""

        # VÍ DỤ: override > Wiktionary(khớp pos) > FVDP > WordNet > Wiktionary(bất kỳ).
        example = ""
        if ov and len(ov) > 3:
            example = ov[3]
        if not example and pos in wk_by_pos and wk_by_pos[pos]["example"]:
            example = wk_by_pos[pos]["example"]
        if not example and fv and fv.get("example_en"):
            example = fv["example_en"]
        if not example:
            example = ex_wn
        if not example and wk_rec and wk_rec["example"]:
            example = wk_rec["example"]

        # ĐỒNG NGHĨA: gộp WordNet + Wiktionary(khớp pos), loại trùng.
        syn_list = list(syn_wn)
        if pos in wk_by_pos and wk_by_pos[pos]["synonyms"]:
            for s in wk_by_pos[pos]["synonyms"].split(", "):
                s = s.strip()
                if s and s.lower() != w and s not in syn_list:
                    syn_list.append(s)
        synonyms = syn_list[:6]

        phonetic = (fv.get("phonetic") if fv else "") or ""
        audio_url = ""
        ipa = ipa_cache.get(w)
        if isinstance(ipa, dict):
            if not phonetic:
                phonetic = ipa.get("phonetic", "")
            audio_url = ipa.get("audio_url", "")

        verb_forms = ""
        if w in IRREGULAR_VERBS:
            v2, v3 = IRREGULAR_VERBS[w]
            verb_forms = f"{w} / {v2} / {v3}"

        records.append({
            "word": w,
            "phonetic": phonetic,
            "audio_url": audio_url,
            "part_of_speech": pos,
            "definition_en": definition_en,
            "meaning_vi": meaning_vi,
            "example": example,
            "synonyms": ", ".join(synonyms),
            "verb_forms": verb_forms,
            "image_url": "",
            "cefr": cefr_map.get(w, ""),
            "topic": assign_topic(w, f"{definition_en} {example}"),
        })

    # Ghi SQLite (schema mở rộng: synonyms, verb_forms)
    if os.path.exists(DB_PATH):
        os.remove(DB_PATH)
    conn = sqlite3.connect(DB_PATH)
    conn.execute("""CREATE TABLE vocabulary (
        id INTEGER PRIMARY KEY AUTOINCREMENT, word TEXT NOT NULL, phonetic TEXT,
        audio_url TEXT, part_of_speech TEXT, definition_en TEXT, meaning_vi TEXT,
        example TEXT, synonyms TEXT, verb_forms TEXT, image_url TEXT, topic TEXT,
        cefr TEXT)""")
    conn.execute("CREATE INDEX idx_vocab_word ON vocabulary(word)")
    conn.execute("CREATE INDEX idx_vocab_topic ON vocabulary(topic)")
    conn.executemany("""INSERT INTO vocabulary (word,phonetic,audio_url,
        part_of_speech,definition_en,meaning_vi,example,synonyms,verb_forms,
        image_url,topic,cefr) VALUES (:word,:phonetic,:audio_url,
        :part_of_speech,:definition_en,:meaning_vi,:example,:synonyms,
        :verb_forms,:image_url,:topic,:cefr)""", records)
    conn.commit(); conn.close()

    json.dump(records, open(JSON_OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=2)

    print(f"\n== KẾT QUẢ ==")
    print(f"Tổng từ: {len(records)} | bỏ (không nghĩa VI): {len(no_vi)}")
    print(f"  có IPA: {sum(1 for r in records if r['phonetic'])}")
    print(f"  có audio: {sum(1 for r in records if r['audio_url'])}")
    print(f"  có ví dụ: {sum(1 for r in records if r['example'])}")
    print(f"  có định nghĩa EN: {sum(1 for r in records if r['definition_en'])}")
    print(f"  có từ đồng nghĩa: {sum(1 for r in records if r['synonyms'])}")
    print(f"  có dạng V2/V3: {sum(1 for r in records if r['verb_forms'])}")
    print(f"  có CEFR: {sum(1 for r in records if r['cefr'])}")
    print(f"  chủ đề: {dict(Counter(r['topic'] for r in records))}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
