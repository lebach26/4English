# -*- coding: utf-8 -*-
"""Sinh app_vi.arb và trang Bảng chữ từ copy_source.py. Chạy check_copy.py trước để có copy_report.json."""
import json, os, re, html
from collections import Counter, OrderedDict
from copylib import load, plain, example, emphasis, with_app, HERE

ROOT = os.path.dirname(HERE)
m = load()
E = m.E
rep = json.load(open(os.path.join(HERE, "copy_report.json"), encoding="utf-8"))
R = {r["key"]: r for r in rep["report"]}
SCR = OrderedDict((s[0], s) for s in m.SCREENS)
order = {k: i for i, k in enumerate(SCR)}
E_sorted = sorted(E, key=lambda e: order[e["scr"]])

# ---------------------------------------------------------------- ARB
arb = OrderedDict()
arb["@@locale"] = "vi"
arb["@@x-generated"] = "Sinh từ copy/copy_source.py. Không sửa tay."
for ent in E_sorted:
    if ent["kind"] == "system":
        continue
    k = ent["key"]
    arb[k] = with_app(m, ent["text"]).replace("**", "")
    meta = OrderedDict()
    desc = f"{SCR[ent['scr']][1]}: {ent['ctx']}"
    if ent["note"]:
        desc += f" ({ent['note']})"
    meta["description"] = desc
    if ent["v"]:
        meta["placeholders"] = OrderedDict((n, {"type": t, "example": str(ex)}) for n, (t, ex) in ent["v"].items())
    meta["x-screen"] = ent["scr"]
    meta["x-kind"] = ent["kind"]
    if R[k].get("limit"):
        meta["x-maxLength"] = R[k]["limit"]
    em = emphasis(m, ent)
    if em:
        meta["x-emphasis"] = em
    if ent["legal"]:
        meta["x-legal"] = True
    arb["@" + k] = meta
json.dump(arb, open(os.path.join(HERE, "app_vi.arb"), "w", encoding="utf-8"), ensure_ascii=False, indent=2)

# ---------------------------------------------------------------- trang
def esc(s): return html.escape(s, quote=True)


def render_text(ent):
    t = esc(with_app(m, ent["text"]))
    t = re.sub(r"\*\*(.+?)\*\*", r"<b>\1</b>", t)
    t = re.sub(r"\{(\w+)\}", r'<span class="ph">{\1}</span>', t)
    return t.replace("\n", "<br>")


ST_CLASS = {"giữ": "keep", "thống nhất": "merge", "sửa": "fix", "mới": "new"}
cnt_st = Counter(e["st"] for e in E)
cnt_legal = sum(1 for e in E if e["legal"])
n_h = sum(1 for r in rep["report"] if r["hifi"])
n_p = sum(1 for r in rep["report"] if r["proto"])
n_arb = sum(1 for e in E if e["kind"] != "system")

rows = []
cur = None
for ent in E_sorted:
    k = ent["key"]; r = R[k]
    if ent["scr"] != cur:
        cur = ent["scr"]; sid, sname, sdesc = SCR[cur]
        label = sname if sid in ("COMMON", "SYS", "CSV", "FMT", "FIN") else f"{sid} {sname}"
        rows.append(f'<tr class="grp" data-scr="{sid}"><td colspan="6"><b>{esc(label)}</b><span>{esc(sdesc)}</span></td></tr>')
    vars_ = ", ".join(f"{n}: {t} ({ex})" for n, (t, ex) in ent["v"].items())
    meta = []
    if vars_: meta.append(f"Biến {esc(vars_)}")
    if ent["req"]: meta.append(esc(ent["req"]))
    if ent["note"]: meta.append(f'<span class="nt">{esc(ent["note"])}</span>')
    lim = r["limit"]
    over = lim and r["length"] > lim
    limtxt = f'{r["length"]}/{lim}' if lim else f'{r["length"]}'
    where = ('<span class="w on" title="Có trong high-fidelity">H</span>' if r["hifi"] else '<span class="w" title="Chưa có trong high-fidelity">H</span>') + \
            ('<span class="w on" title="Có trong prototype">P</span>' if r["proto"] else '<span class="w" title="Chưa có trong prototype">P</span>')
    legal = '<span class="lg">Pháp lý</span>' if ent["legal"] else ""
    search = " ".join([k, plain(m, ent["text"]), ent["ctx"], ent["note"] or "", ent["req"] or ""]).lower()
    rows.append(
        f'<tr data-scr="{ent["scr"]}" data-st="{ST_CLASS[ent["st"]]}" data-kind="{ent["kind"]}" data-legal="{1 if ent["legal"] else 0}" data-q="{esc(search)}">'
        f'<td class="k"><code>{esc(k)}</code><span class="kd">{esc(m.KINDS[ent["kind"]][0])}</span></td>'
        f'<td class="tx"><div class="t">{render_text(ent)}</div>{legal}<div class="mt">{" · ".join(meta)}</div></td>'
        f'<td class="cx">{esc(ent["ctx"])}</td>'
        f'<td class="num{" over" if over else ""}">{limtxt}</td>'
        f'<td><span class="tag {ST_CLASS[ent["st"]]}">{esc(ent["st"].capitalize())}</span></td>'
        f'<td class="wh">{where}</td></tr>')

changed = [e for e in E_sorted if e["st"] in ("sửa", "thống nhất")]
ch_rows = "".join(
    f'<tr><td><code>{esc(e["key"])}</code></td><td>{esc(e["scr"])}</td><td>{render_text(e)}</td><td>{esc(e["note"] or "")}</td><td><span class="tag {ST_CLASS[e["st"]]}">{esc(e["st"].capitalize())}</span></td></tr>'
    for e in changed)
new_rows = "".join(
    f'<li><code>{esc(e["key"])}</code> <span class="muted">{esc(e["scr"])}</span> {render_text(e)}{(" <span class=\"muted\">· " + esc(e["note"]) + "</span>") if e["note"] else ""}</li>'
    for e in E_sorted if e["st"] == "mới")

scr_opts = "".join(f'<option value="{sid}">{esc(sid + " " + n if sid not in ("COMMON","SYS","CSV","FMT","FIN") else n)}</option>' for sid, n, _ in m.SCREENS)
kind_opts = "".join(f'<option value="{k}">{esc(v[0])}</option>' for k, v in m.KINDS.items())

# phần pháp lý: theo màn, dạng văn bản
legal_blocks = []
for sid, sname, _ in m.SCREENS:
    items = [e for e in E_sorted if e["scr"] == sid and e["legal"]]
    if not items: continue
    lis = "".join(f'<li><span class="lk">{esc(e["ctx"])}</span>{render_text(e)}</li>' for e in items)
    legal_blocks.append(f'<div class="lgb"><h4>{esc(sid)} · {esc(sname)}</h4><ul>{lis}</ul></div>')

tpl = open(os.path.join(HERE, "copy_template.html"), encoding="utf-8").read()
out = (tpl.replace("{{N}}", str(len(E))).replace("{{N_ARB}}", str(n_arb))
       .replace("{{N_KEEP}}", str(cnt_st["giữ"])).replace("{{N_MERGE}}", str(cnt_st["thống nhất"]))
       .replace("{{N_FIX}}", str(cnt_st["sửa"])).replace("{{N_NEW}}", str(cnt_st["mới"]))
       .replace("{{N_LEGAL}}", str(cnt_legal)).replace("{{N_H}}", str(n_h)).replace("{{N_P}}", str(n_p))
       .replace("{{N_ERR}}", str(len(rep["errors"]))).replace("{{N_UNK}}", str(len(rep["unknown_hifi"]) + len(rep["unknown_proto"])))
       .replace("{{ROWS}}", "\n".join(rows)).replace("{{CHANGED}}", ch_rows).replace("{{NEWLIST}}", new_rows)
       .replace("{{SCR_OPTS}}", scr_opts).replace("{{KIND_OPTS}}", kind_opts)
       .replace("{{LEGAL}}", "\n".join(legal_blocks)).replace("{{APP}}", m.APP))
assert "{{" not in out, re.findall(r"\{\{\w+\}\}", out)
open(os.path.join(ROOT, "bang-chu.html"), "w", encoding="utf-8").write(out)
print("ARB", n_arb, "mục; trang", len(out))
