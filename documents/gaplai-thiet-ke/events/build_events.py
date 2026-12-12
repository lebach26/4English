# -*- coding: utf-8 -*-
"""Sinh events.json và trang Bảng sự kiện từ events_source.py.
Nếu có test_report.json (do test_events.py tạo) thì đưa kết quả chạy thử prototype vào trang."""
import json, os, html, importlib.util
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
spec = importlib.util.spec_from_file_location("events_source", os.path.join(HERE, "events_source.py"))
S = importlib.util.module_from_spec(spec); spec.loader.exec_module(S)


def esc(x): return html.escape(str(x), quote=True)


# ---------------------------------------------------------------- events.json
schema = {"version": "0.1", "generated_from": "events/events_source.py",
          "rules": ["Chỉ gửi khi người dùng đã đồng ý (YC-9.1).",
                    "Chỉ các thuộc tính khai báo ở đây; không thuộc tính nào là chữ tự do (YC-9.2).",
                    "Mất mạng thì giữ trong hàng đợi trên máy, gửi khi có mạng, giữ thời điểm gốc (YC-9.3).",
                    "Rút đồng ý: dừng gửi ngay và xóa hàng đợi (YC-6.4)."],
          "common": [{"name": n, "type": t, "values": v, "desc": d} for n, t, v, d in S.COMMON],
          "events": {}, "metrics": []}
for e in S.EVENTS:
    props = {}
    for p in e["props"]:
        d = {"type": p["type"], "desc": p["desc"]}
        if p["type"] == "enum": d["values"] = [v for v, _ in p["values"]]
        if p["type"] == "int": d["min"], d["max"] = p["values"]
        props[p["name"]] = d
    schema["events"][e["name"]] = {"req": e["req"], "when": e["when"], "not_when": e["not_when"],
                                  "screens": [s for s, _ in e["screens"]], "properties": props,
                                  "metrics": e["metrics"], "status": e["status"]}
schema["metrics"] = [{"id": i, "name": n, "formula": f, "target": t, "events": ev} for i, n, f, t, ev in S.METRICS]
json.dump(schema, open(os.path.join(HERE, "events.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=2)

# ---------------------------------------------------------------- trang
test = None
tp = os.path.join(HERE, "test_report.json")
if os.path.exists(tp): test = json.load(open(tp, encoding="utf-8"))

ST = {"giữ": "keep", "làm rõ": "merge", "đề xuất": "fix"}
MET = {i: n for i, n, *_ in S.METRICS}


def prop_html(p):
    if p["type"] == "enum":
        vals = "".join(f'<li><code>{esc(v)}</code> {esc(l)}</li>' for v, l in p["values"])
        tv = f'<ul class="vals">{vals}</ul>'
    elif p["type"] == "int":
        tv = f'<span class="muted">số nguyên {p["values"][0]}–{p["values"][1]}</span>'
    else:
        tv = '<span class="muted"><code>true</code> hoặc <code>false</code></span>'
    tag = f' <span class="tag fix">Đề xuất</span>' if p["status"] == "đề xuất" else (f' <span class="tag merge">Làm rõ</span>' if p["status"] == "làm rõ" else "")
    return f'<tr><td><code>{esc(p["name"])}</code>{tag}</td><td>{esc(p["desc"])}</td><td>{tv}</td></tr>'


cards = []
for e in S.EVENTS:
    scr = "".join(f'<li><b>{esc(s)}</b> {esc(a)}</li>' for s, a in e["screens"])
    props = "".join(prop_html(p) for p in e["props"]) or '<tr><td colspan="3" class="muted">Không có thuộc tính riêng</td></tr>'
    mets = " ".join(f'<span class="mchip" title="{esc(MET[m])}">{m}</span>' for m in e["metrics"])
    tested = ""
    if test:
        n = test["counts"].get(e["name"], 0)
        tested = f'<span class="tst {"ok" if n else "no"}">{"Đã chạy thử trong prototype: " + str(n) + " lần" if n else "Chưa phát sinh trong lần chạy thử"}</span>'
    cards.append(f'''<article class="evc" id="ev-{e["name"]}">
<header><h3><code>{esc(e["name"])}</code></h3><span class="tag {ST[e["status"]]}">{esc(e["status"].capitalize())}</span><span class="req">{esc(e["req"])}</span></header>
<p><b>Khi nào:</b> {esc(e["when"])}</p>
{f'<p class="muted"><b>Không gửi khi:</b> {esc(e["not_when"])}</p>' if e["not_when"] else ''}
<div class="cols"><div><h4>Màn và thao tác</h4><ul class="scr">{scr}</ul></div>
<div class="pt"><h4>Thuộc tính riêng</h4><div class="tbl"><table><tbody>{props}</tbody></table></div></div></div>
<p class="foot"><span>Chỉ số dùng: {mets or '<span class="muted">không</span>'}</span>{tested}</p>
{f'<p class="nt">{esc(e["note"])}</p>' if e["note"] else ''}
</article>''')

# bảng màn × sự kiện
screen_rows = {}
for e in S.EVENTS:
    for s, a in e["screens"]:
        for one in [x.strip() for x in s.replace("→", ",").replace("(khối Xong bài)", "").split(",")]:
            if not one: continue
            screen_rows.setdefault(one, [])
            if e["name"] not in screen_rows[one]: screen_rows[one].append(e["name"])
order = ["OB-01", "OB-02", "HM-01", "LN-01", "EN-01", "RD-01", "RD-02", "LK-01", "LK-02", "RV-01", "RV-02", "VB-01", "VB-02", "HS-01", "HS-02", "ST-01", "ST-02", "DL-01"]
sm = "".join(f'<tr><td><b>{s}</b></td><td>{" ".join(f"<a href=\"#ev-{n}\"><code>{n}</code></a>" for n in screen_rows.get(s, []))}</td></tr>' for s in order if s in screen_rows)
no_ev = [s for s in ["LK-03", "RD-03", "VB-03", "ST-03", "ST-04", "SX-01"]]

metrics = "".join(f'<tr><td><b>{i}</b></td><td><b>{esc(n)}</b><div class="muted">{esc(f)}</div></td><td>{esc(t)}</td><td>{" ".join("<code>"+esc(x)+"</code>" for x in ev)}</td></tr>' for i, n, f, t, ev in S.METRICS)
decisions = "".join(f'<li><b>{i} {esc(t)}.</b> {esc(d)}</li>' for i, t, d in S.DECISIONS)
common = "".join(f'<tr><td><code>{esc(n)}</code></td><td>{esc(d)}</td><td>{"".join("<code>"+v+"</code> " for v in v) if v else "<span class=muted>"+esc(t)+"</span>"}</td></tr>' for n, t, v, d in S.COMMON)

test_html = ""
if test:
    test_html = f'''<div class="stats">
<div><b>{test["fired"]}/{len(S.EVENTS)}</b><span>sự kiện đã phát sinh khi chạy các luồng</span></div>
<div><b>{test["total"]}</b><span>bản ghi được kiểm thuộc tính</span></div>
<div><b>{test["invalid"]}</b><span>bản ghi có thuộc tính sai kiểu hoặc ngoài danh sách</span></div>
<div><b>{test["leaks"]}</b><span>bản ghi chứa chữ của bài, câu, từ hay link</span></div>
<div><b>{test["unsent_ok"]}</b><span>trường hợp không gửi đúng quy tắc (chưa đồng ý, rút đồng ý)</span></div>
</div>
<p class="muted">Kiểm bằng <code>events/test_events.py</code>: chạy 9 luồng của prototype trong Chromium, lấy mọi sự kiện ghi được, so với <code>events.json</code>, và dò chữ của bài, tiêu đề, tên miền, từ trong từng giá trị.</p>'''

tpl = open(os.path.join(HERE, "events_template.html"), encoding="utf-8").read()
out = (tpl.replace("{{CARDS}}", "\n".join(cards)).replace("{{SCREENS}}", sm).replace("{{METRICS}}", metrics)
       .replace("{{DECISIONS}}", decisions).replace("{{COMMON}}", common).replace("{{TEST}}", test_html)
       .replace("{{NOEV}}", ", ".join(no_ev)).replace("{{N}}", str(len(S.EVENTS))))
assert "{{" not in out
open(os.path.join(ROOT, "bang-su-kien.html"), "w", encoding="utf-8").write(out)
print("events", len(S.EVENTS), "page", len(out))
