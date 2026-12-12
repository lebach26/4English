# -*- coding: utf-8 -*-
"""Sinh trang Gói bàn giao (ban-giao.html) từ các nguồn chuẩn:
copy/copy_source.py (chữ), events/events_source.py (sự kiện), hifi.html (khung và chú thích),
prototype.html (ghi chú màn, bảng màn), và kết quả chạy các script kiểm.
Chạy: python3 handoff/build_handoff.py  [--no-checks để bỏ qua việc chạy lại script kiểm]"""
import os, re, sys, json, html, subprocess, importlib.util, datetime

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)


def load(name, rel):
    spec = importlib.util.spec_from_file_location(name, os.path.join(ROOT, rel))
    m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m); return m


C = load("copy_source", "copy/copy_source.py")
EV = load("events_source", "events/events_source.py")
esc = lambda x: html.escape(str(x), quote=True)

ORDER = ["OB-01", "OB-02", "HM-01", "LN-01", "EN-01", "SX-01", "RD-01", "RD-02", "RD-03", "LK-01", "LK-02", "LK-03",
         "RV-01", "RV-02", "VB-01", "VB-02", "VB-03", "HS-01", "HS-02", "ST-01", "ST-02", "ST-03", "ST-04", "DL-01"]
GROUPS = [("Bắt đầu và mở bài", ["OB-01", "OB-02", "HM-01", "LN-01", "EN-01", "SX-01"]),
          ("Đọc, tra, dịch", ["RD-01", "RD-02", "RD-03", "LK-01", "LK-02", "LK-03"]),
          ("Gặp lại", ["RV-01", "RV-02"]),
          ("Sổ từ và lịch sử", ["VB-01", "VB-02", "VB-03", "HS-01", "HS-02"]),
          ("Cài đặt và dữ liệu", ["ST-01", "ST-02", "ST-03", "ST-04", "DL-01"])]
SCR = {s: (n, k) for s, n, k in C.SCREENS}

# ---------------------------------------------------------------- high-fidelity: khung và chú thích
def hifi_frames():
    from playwright.sync_api import sync_playwright
    with sync_playwright() as p:
        b = p.chromium.launch(); pg = b.new_page(viewport={"width": 1300, "height": 1000})
        pg.route("**/fonts.googleapis.com/**", lambda r: r.abort())
        pg.goto("file://" + os.path.join(ROOT, "hifi.html")); pg.wait_for_timeout(500)
        d = pg.evaluate("""()=>[...document.querySelectorAll('.scr')].map(s=>{
            const id=s.querySelector('.cap .id'); const st=id.querySelector('.st');
            return {id:(id.firstChild.textContent||'').trim(), st:st?st.textContent.trim():'', name:s.querySelector('.cap h3').textContent.trim(),
                    grp:(s.closest('.screens').previousElementSibling.querySelector('h2')||{}).textContent||'',
                    lg:[...s.querySelectorAll('.legend li')].map(li=>li.textContent.trim())};})""")
        ver = pg.evaluate("(document.querySelector('.meta span')||{}).textContent||''")
        b.close()
    return d, ver


# ---------------------------------------------------------------- prototype: ghi chú màn và bảng màn
proto = open(os.path.join(ROOT, "prototype.html"), encoding="utf-8").read()
NOTES = {}
for m in re.finditer(r'"([A-Z]{2}-\d\d)":\{n:"((?:[^"\\]|\\.)*)",goal:"((?:[^"\\]|\\.)*)",req:"((?:[^"\\]|\\.)*)"', proto):
    dec = lambda s: json.loads('"' + s + '"')
    NOTES[m.group(1)] = {"goal": dec(m.group(3)), "req": dec(m.group(4))}
PTABLE = {}
for m in re.finditer(r'<tr><td>([A-Z]{2}-\d\d)</td><td>([^<]*)</td><td>([^<]*)</td><td>([^<]*)</td><td>([^<]*)</td><td>([^<]*)</td></tr>', proto):
    PTABLE[m.group(1)] = {"acts": html.unescape(m.group(3)), "comp": html.unescape(m.group(4)), "states": html.unescape(m.group(5)), "proto": html.unescape(m.group(6))}
PVER = re.search(r'<strong>Phiên bản</strong> ([0-9.]+)', proto).group(1)

# ---------------------------------------------------------------- chữ và sự kiện theo màn
COPY = {}
for e in C.E:
    scr = "RD-01" if e["scr"] == "FIN" else e["scr"]
    COPY.setdefault(scr, []).append(e)
EVS = {}
for e in EV.EVENTS:
    for s, act in e["screens"]:
        for one in [x.strip() for x in s.replace("→", ",").replace("(khối Xong bài)", "").split(",")]:
            if one in ORDER:
                EVS.setdefault(one, [])
                if e["name"] not in [x[0] for x in EVS[one]]: EVS[one].append((e["name"], act))

# ---------------------------------------------------------------- kết quả các script kiểm
def run(cmd, pat):
    try:
        out = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, timeout=600).stdout
    except Exception as ex:
        return f"không chạy được: {ex}"
    lines = [l for l in out.splitlines() if re.search(pat, l)]
    return " · ".join(l.strip() for l in lines) or out.strip().splitlines()[-1]


CHECKS = [
    ("tokens/check_tokens.py", "Token trong high-fidelity, prototype khớp tệp sinh; không giá trị lệch", ["python3", "tokens/check_tokens.py"], r"TỔNG LỆCH"),
    ("tokens/check_ds.py", "Trang Hệ thống thiết kế không còn giá trị cũ; mọi tên trong <code> là token hoặc mã chữ có thật", ["python3", "tokens/check_ds.py"], r"Hệ thống thiết kế:"),
    ("copy/check_copy.py", "Mọi chữ giao diện ở high-fidelity và prototype có trong Bảng chữ; không chữ cấm; độ dài trong giới hạn", ["python3", "copy/check_copy.py"], r"Mục:|Có trong"),
    ("events/test_events.py", "Chạy các luồng prototype, kiểm mọi bản ghi sự kiện với events.json, dò lộ nội dung", ["python3", "events/test_events.py"], r"Đã phát sinh"),
]
results = {}
if "--no-checks" not in sys.argv:
    for f, what, cmd, pat in CHECKS:
        results[f] = run(cmd, pat)
else:
    prev = os.path.join(HERE, "check_results.json")
    if os.path.exists(prev): results = json.load(open(prev, encoding="utf-8"))
json.dump(results, open(os.path.join(HERE, "check_results.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

frames, HVER = hifi_frames()
FR = {}
for f in frames:
    for one in [x.strip() for x in f["id"].split("+")]:
        FR.setdefault(one, []).append(f)

# ---------------------------------------------------------------- dựng trang
URL = {
    "req": None,
    "ds": "https://claude.ai/artifact/PYUJuRT8c4TL8ro6NV87me",
    "hifi": "https://claude.ai/artifact/CDKFJU3a9VofjN4aaSmqCP",
    "proto": "https://claude.ai/artifact/2X3DLDTicGM7Fy7Bbta6Te",
    "chu": "https://claude.ai/artifact/PADGLJug9dVTP2GV1yNhSg",
    "ev": "https://claude.ai/artifact/X7iTkwcX6bct5Kbn16pczz",
    "test": "https://claude.ai/artifact/VQCtKDEEm8hbbLhoZqJThc",
    "audit": "https://claude.ai/artifact/DaoN9spXRKL4Zv9s6UmWre",
}


def a(key, text):
    return f'<a href="{URL[key]}" target="_blank" rel="noopener">{text}</a>' if URL.get(key) else text


def screen_block(s):
    name, kind = SCR[s]
    note = NOTES.get(s, {}); pt = PTABLE.get(s, {})
    fr = FR.get(s, []); cp = COPY.get(s, []); ev = EVS.get(s, [])
    meta = [f'<span><b>Dạng</b> {esc(kind)}</span>']
    if note.get("req"): meta.append(f'<span><b>Yêu cầu</b> {esc(note["req"])}</span>')
    if pt.get("comp"): meta.append(f'<span><b>Thành phần</b> {esc(pt["comp"])}</span>')
    if pt.get("proto"): meta.append(f'<span><b>Prototype</b> {esc(pt["proto"])}</span>')
    goal = f'<p class="goal">{esc(note["goal"])}</p>' if note.get("goal") else ""
    items, n = [], 0
    for f in fr:
        label = f["id"] + (" · " + f["st"] if f["st"] else "")
        lis = []
        for i, t in enumerate(f["lg"]):
            n += 1
            cid = f"c-{s}-{n}"
            lis.append(f'<li><input type="checkbox" id="{cid}"><label for="{cid}">{esc(t)}</label></li>')
        items.append(f'<div class="fr"><h4>{esc(label)} <span class="muted">· {esc(f["name"])}</span></h4><ul class="chk">{"".join(lis)}</ul></div>')
    evh = "".join(f'<li><a href="{URL["ev"]}#ev-{esc(nm)}" target="_blank" rel="noopener"><code>{esc(nm)}</code></a> <span class="muted">{esc(act)}</span></li>' for nm, act in ev) or '<li class="muted">Màn này không gửi sự kiện riêng.</li>'
    kinds = {}
    for e in cp: kinds[e["kind"]] = kinds.get(e["kind"], 0) + 1
    keys = " ".join(f'<code title="{esc(e["text"])}">{esc(e["key"])}</code>' for e in cp)
    return f'''<details class="scr" id="{s}">
<summary><span class="sid">{s}</span><span class="sn">{esc(name)}</span><span class="cnt">{len(fr)} khung · {len(cp)} chữ · {len(ev)} sự kiện</span></summary>
<div class="sb">
<div class="smeta">{"".join(meta)}</div>{goal}
<h3>So với khung high-fidelity</h3>
{"".join(items) or '<p class="muted">Không có khung riêng.</p>'}
<div class="two"><div><h3>Sự kiện</h3><ul class="plain ev">{evh}</ul></div>
<div><h3>Mã chữ trong <code>app_vi.arb</code></h3><p class="keys">{keys or '<span class="muted">Không có.</span>'}</p></div></div>
</div></details>'''


blocks = []
for g, ids in GROUPS:
    blocks.append(f'<h3 class="gh">{esc(g)}</h3>' + "\n".join(screen_block(s) for s in ids))

total_frames = len(frames)
total_checks = sum(b.count('type="checkbox"') for b in blocks)
chk_rows = "".join(f'<tr><td><code>{esc(f)}</code></td><td>{esc(what)}</td><td class="res">{esc(results.get(f, "chưa chạy"))}</td></tr>' for f, what, cmd, pat in CHECKS)
today = datetime.date(2026, 10, 14).strftime("%d/%m/%Y")

tpl = open(os.path.join(HERE, "handoff_template.html"), encoding="utf-8").read()
out = (tpl.replace("{{SCREENS}}", "\n".join(blocks)).replace("{{CHECKS}}", chk_rows)
       .replace("{{NFRAMES}}", str(total_frames)).replace("{{NCHECKS}}", str(total_checks))
       .replace("{{NCOPY}}", str(len([k for k in json.load(open(os.path.join(ROOT, "copy", "app_vi.arb"), encoding="utf-8")) if not k.startswith("@")]))).replace("{{NEV}}", str(len(EV.EVENTS)))
       .replace("{{HVER}}", esc(re.sub(r"^\s*Phiên bản\s*", "", HVER))).replace("{{PVER}}", PVER).replace("{{DATE}}", today))
for k, v in URL.items():
    out = out.replace("{{URL_" + k + "}}", v or "#")
assert "{{" not in out, re.findall(r"\{\{[A-Z_a-z]+\}\}", out)
open(os.path.join(ROOT, "ban-giao.html"), "w", encoding="utf-8").write(out)
print("ban-giao.html", len(out), "khung", total_frames, "mục kiểm", total_checks)
