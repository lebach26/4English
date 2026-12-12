# -*- coding: utf-8 -*-
"""So khớp bảng chữ với high-fidelity và prototype.

Báo:
  1. Lỗi trong nguồn: mã trùng, biến khai báo thiếu hoặc thừa, chữ vượt giới hạn.
  2. Chữ cấm (trái #67, YC-8.7) trong bảng chữ, high-fidelity và prototype.
  3. Chuỗi giao diện có trong high-fidelity hoặc prototype mà bảng chữ không có.
  4. Mục của bảng chữ có hay không ở từng nguồn (ghi vào copy_report.json).
Chạy: python3 check_copy.py  (thoát mã 1 nếu còn lỗi ở 1, 2 hoặc 3)
"""
import re, json, sys, html, os
from copylib import load, norm, plain, example, entry_regex, chunks, skeleton, literal_len, PH, VI, HERE

ROOT = os.path.dirname(HERE)
HIFI = os.path.join(ROOT, "hifi.html")
PROTO = os.path.join(ROOT, "prototype.html")

BANNED = [
    (r"\bôn\b", "#67: giao diện gọi ôn là Gặp lại"),
    (r"\bphiên (?!bản)", "#67: gọi là lượt Gặp lại"),
    (r"(?:\d+|\{\w+\}) thẻ", "#67: đếm bằng từ"),
    (r"quá hạn", "YC-8.7"),
    (r"bỏ lỡ|còn nợ|chuỗi ngày|đừng để mất", "YC-8.7: lời văn gây cảm giác có lỗi"),
]

# Nội dung (từ điển, bài, ngày) không phải chữ giao diện
CONTENT_EXTRA = [
    "Wiktionary và các nguồn mở", "Chọn hết", "Sao chép",
    "thương lượng, đàm phán", "vượt qua (chướng ngại, khúc quanh)", "do dự, ngập ngừng",
    "triển khai, tung ra", "triển khai (phần mềm)", "nhận thấy, trải qua", "QUẢNG CÁO",
    "miễn cưỡng, không sẵn lòng",
    # ví dụ một dòng ghi chú thay đổi chính sách (OB-01 đồng ý lại): nội dung lấy từ chính sách, không phải chữ giao diện
    "Thêm phiên bản hệ điều hành vào sự kiện sử dụng, để tìm lỗi chỉ xảy ra trên một số máy.",
]
CONTENT_RE = [re.compile(r"^Thứ (Hai|Ba|Tư|Năm|Sáu|Bảy)|^Chủ nhật"), re.compile(r"^/[^/]+/( · .+)?$")]
PROTO_SKIP_PREFIX = ("Mô phỏng", "Menu:", "Nghĩa mẫu", "Ảnh minh họa", "Trang gốc hiển thị trong khung",
                     "VB-03 Sửa câu gốc", "Người dùng tự mở", "Lần đầu mở qua Chia sẻ", "Bấm “Bắt đầu”",
                     "Chạm một bài để đọc tiếp", "Cuối bài: khối", "nghĩa mẫu", "Không có mạng\u0000", "không gửi:")


def hifi_data():
    from playwright.sync_api import sync_playwright
    with sync_playwright() as p:
        b = p.chromium.launch(); pg = b.new_page(viewport={"width": 1300, "height": 1000})
        pg.route("**/fonts.googleapis.com/**", lambda r: r.abort())
        pg.goto("file://" + HIFI); pg.wait_for_timeout(400)
        d = pg.evaluate("""()=>{
          const frames=[];
          document.querySelectorAll('.scr').forEach(scr=>{
            const id=((scr.querySelector('.cap .id')||{}).textContent||'').trim(); const h=((scr.querySelector('.cap h3')||{}).textContent||'').trim();
            const ph=scr.querySelector('.phone'); if(!ph) return;
            const frags=[]; const w=document.createTreeWalker(ph,NodeFilter.SHOW_TEXT); let n;
            while(n=w.nextNode()){const t=n.textContent.replace(/\\s+/g,' ').trim(); if(!t) continue;
              const ff=getComputedStyle(n.parentElement).fontFamily;
              frags.push({t, serif:/Literata|Georgia/.test(ff)&&!/Vietnam/.test(ff)});}
            ph.querySelectorAll('[aria-label],[placeholder]').forEach(el=>['aria-label','placeholder'].forEach(a=>{const v=el.getAttribute(a); if(v&&el!==ph) frags.push({t:v,serif:false,attr:a})}));
            frames.push({id, h, text:ph.innerText, frags});
          });
          return frames;}""")
        b.close()
    return d


def proto_data():
    src = open(PROTO, encoding="utf-8").read()
    start = src.index("<script>")
    js = src[start:]
    base = src[:start].count("\n") + 1
    # khoảng dòng không phải chữ giao diện: dữ liệu từ điển, bài, ghi chú thiết kế, các luồng thử
    def line_of(pos): return base + js[:pos].count("\n")
    skip = []
    for a, bname in [("function S(", "var ui"), ("var NOTES", "function shell"), ("var EVLOG", "function esc("), ("function reset", None)]:
        i = js.find(a)
        if i < 0: continue
        j = js.find(bname, i) if bname else len(js)
        skip.append((i, j if j > 0 else len(js)))
    lit = re.compile(r"'((?:[^'\\\n]|\\.)*)'|\"((?:[^\"\\\n]|\\.)*)\"")
    literals, content = [], []
    for mm in lit.finditer(js):
        raw = mm.group(1) if mm.group(1) is not None else mm.group(2)
        try: s = raw.encode("latin-1", "backslashreplace").decode("unicode_escape")
        except Exception: s = raw
        s = s.encode("utf-16", "surrogatepass").decode("utf-16")
        attrs = re.findall(r'(?:aria-label|placeholder)="([^"]+)"', s)
        s2 = re.sub(r"<[^>]*>", "\u0000", s)
        in_skip = any(a <= mm.start() < b for a, b in skip)
        in_data = bool(skip) and skip[0][0] <= mm.start() < skip[0][1]   # chỉ khối dữ liệu từ điển, bài mới là nội dung
        if in_data: content.append((line_of(mm.start()), html.unescape(s2), attrs))
        elif not in_skip: literals.append((line_of(mm.start()), html.unescape(s2), attrs))
    return literals, content, src


def main():
    m = load()
    E = m.E
    errors, warns = [], []
    # 1. nguồn
    keys = set()
    scr_ids = {s[0] for s in m.SCREENS}
    for ent in E:
        k = ent["key"]
        if k in keys: errors.append(f"Mã trùng: {k}")
        keys.add(k)
        if not re.fullmatch(r"[a-z][A-Za-z0-9]*", k): errors.append(f"Mã không hợp lệ cho ARB: {k}")
        if ent["scr"] not in scr_ids: errors.append(f"{k}: màn {ent['scr']} không có trong SCREENS")
        if ent["kind"] not in m.KINDS: errors.append(f"{k}: loại {ent['kind']} không có")
        used = set(PH.findall(ent["text"])) - {"app"}
        decl = set(ent["v"])
        if ent["kind"] != "format" or used:
            if used - decl: errors.append(f"{k}: biến chưa khai báo {sorted(used - decl)}")
            if decl - used: errors.append(f"{k}: biến khai báo mà không dùng {sorted(decl - used)}")
        lim = ent["max"] if ent["max"] is not None else m.KINDS[ent["kind"]][1]
        ent["_limit"] = lim
        ent["_len"] = len(example(m, ent))
        if lim and ent["_len"] > lim: errors.append(f"{k}: dài {ent['_len']} > {lim} ký tự: {example(m, ent)}")
        if ent["st"] not in m.STATUS: errors.append(f"{k}: trạng thái {ent['st']} không có")
    # 2. chữ cấm trong bảng chữ
    for ent in E:
        if ent["kind"] in ("format",): continue
        for pat, why in BANNED:
            if re.search(pat, plain(m, ent["text"]), re.I): errors.append(f"Bảng chữ {ent['key']}: \"{plain(m, ent['text'])}\" ({why})")

    content_texts = set(norm(x).lower() for x in CONTENT_EXTRA)
    literals, proto_content, proto_src = proto_data()
    for _, s, _ in proto_content:
        for f in s.split("\u0000"):
            f = norm(f)
            if f: content_texts.add(f.lower())

    regs = [(ent, entry_regex(m, ent)) for ent in E if literal_len(m, ent) >= 2 or any(t == "int" or n in ("ago", "when") for n, (t, _) in ent["v"].items())]
    skels = [skeleton(m, ent) for ent in E]
    examples = [norm(example(m, ent)).lower() for ent in E] + [norm(a).lower() for ent in E for a in ent["alt"]]

    def covered(f):
        g = norm(f)
        g2 = re.sub(r"^(?:\">|[·:\s\"\(])+|[\s·:\"\(]+$", "", g)
        if not g2: return True
        low = g2.lower()
        if low in content_texts: return True
        if any(r.search(g2) for r in CONTENT_RE): return True
        sk = re.sub(r"\d+", "#", low)
        if any(sk in s for s in skels): return True
        if any(low in x for x in examples): return True
        for ent, r in regs:
            if r.fullmatch(g2) or r.fullmatch(g.strip()): return True
        return False

    # 3a. high-fidelity
    frames = hifi_data()
    hifi_text = [norm(fr["text"].replace("\n", " ")) for fr in frames]
    unknown_hifi = []
    for fr in frames:
        for fg in fr["frags"]:
            t = fg["t"]
            if fg.get("serif") and not re.search(r"Gặp một từ|Từ bạn|hôm nay, ngày mai|rồi bấm|^Lưu$|^lưu$", t): continue
            if not VI.search(t) and t not in ("Xong", "Kem"): continue
            for pat, why in BANNED:
                if re.search(pat, t, re.I): errors.append(f"High-fidelity {fr['id']}: \"{t}\" ({why})")
            if fg.get("attr") == "aria-label" and t == fr["h"]: continue
            if not covered(t): unknown_hifi.append((fr["id"], t))
    # frame titles as aria-labels on phones are design annotations; skip them
    # 3b. prototype
    unknown_proto = []
    proto_corpus = "\u0001".join(norm(s.replace("\u0000", "\u0002")) for _, s, _ in literals)
    proto_corpus_l = proto_corpus.lower()
    for line, s, attrs in literals:
        frs = [x for x in s.split("\u0000")] + attrs
        for f in frs:
            f = norm(f)
            if len(f) < 2 or '="' in f or f.endswith("=") or f.startswith(("<", "#", ".", "data-")): continue
            if not VI.search(f) and f not in ("Xong", "Kem", "Trắng"): continue
            if f.startswith(PROTO_SKIP_PREFIX) or "prototype" in f or "(mô phỏng)" in f: continue
            for pat, why in BANNED:
                if re.search(pat, f, re.I): errors.append(f"Prototype dòng {line}: \"{f}\" ({why})")
            if not covered(f): unknown_proto.append((line, f))
    # 4. có mặt ở đâu
    report = []
    for ent in E:
        r = entry_regex(m, ent)
        in_h = any(r.search(t) for t in hifi_text)
        cs = chunks(m, ent)
        in_p = bool(cs) and all(c.lower() in proto_corpus_l for c in cs)
        report.append(dict(key=ent["key"], hifi=in_h, proto=in_p, length=ent["_len"], limit=ent["_limit"]))
    # trùng lặp chữ khác mã (cùng chữ, khác ngữ cảnh là bình thường; chỉ báo để biết)
    seen = {}
    for ent in E:
        seen.setdefault(plain(m, ent["text"]), []).append(ent["key"])
    dups = {t: ks for t, ks in seen.items() if len(ks) > 1}

    json.dump(dict(report=report, unknown_hifi=unknown_hifi, unknown_proto=unknown_proto, errors=errors, dups=dups),
              open(os.path.join(HERE, "copy_report.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    uh = sorted(set(unknown_hifi)); up = sorted(set(unknown_proto), key=lambda x: x[0])
    print(f"Mục: {len(E)}  | lỗi: {len(errors)}  | chữ lạ ở high-fidelity: {len(set(t for _, t in uh))}  | chữ lạ ở prototype: {len(set(t for _, t in up))}")
    for x in errors: print("  LỖI", x)
    seen_t = set()
    for fid, t in uh:
        if t in seen_t: continue
        seen_t.add(t); print("  HIFI", fid, "|", t)
    seen_t = set()
    for line, t in up:
        if t in seen_t: continue
        seen_t.add(t); print("  PROTO", line, "|", t)
    nh = sum(1 for r in report if r["hifi"]); npr = sum(1 for r in report if r["proto"])
    print(f"Có trong high-fidelity: {nh}/{len(E)}; có trong prototype: {npr}/{len(E)}")
    return 1 if (errors or uh or up) else 0


if __name__ == "__main__":
    sys.exit(main())
