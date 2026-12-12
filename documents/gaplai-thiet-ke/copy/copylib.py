# -*- coding: utf-8 -*-
"""Hàm dùng chung cho build_copy.py và check_copy.py."""
import re, importlib.util, os

HERE = os.path.dirname(os.path.abspath(__file__))
PH = re.compile(r"\{(\w+)\}")
VI = re.compile(r"[àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ]", re.I)
REL = r"(?:hôm nay|hôm qua|\d+ ngày trước|\d+ tháng trước|trước đây)"


def load():
    spec = importlib.util.spec_from_file_location("copy_source", os.path.join(HERE, "copy_source.py"))
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


def norm(s):
    s = s.replace("“", '"').replace("”", '"').replace("’", "'").replace(" ", " ")
    s = s.replace("...", "…")
    return re.sub(r"\s+", " ", s).strip()


def with_app(m, text):
    return text.replace("{app}", m.APP)


def plain(m, text):
    """Chữ đã thay {app}, bỏ dấu ** và xuống dòng."""
    return with_app(m, text).replace("**", "").replace("\n", " ")


def example(m, ent):
    t = plain(m, ent["text"])
    for k, (_, ex) in ent["v"].items():
        t = t.replace("{" + k + "}", str(ex))
    return t


def emphasis(m, ent):
    return [with_app(m, x) for x in re.findall(r"\*\*(.+?)\*\*", ent["text"])]


def ph_regex(name, typ):
    if typ == "int":
        return r"\d+(?:[.,]\d+)?"
    if name in ("ago", "when"):
        return REL
    return r".+?"


def entry_regex(m, ent):
    t = norm(plain(m, ent["text"]))
    parts, pos = [], 0
    for mm in PH.finditer(t):
        parts.append(re.escape(t[pos:mm.start()]))
        typ = ent["v"].get(mm.group(1), ("String", ""))[0]
        parts.append(ph_regex(mm.group(1), typ))
        pos = mm.end()
    parts.append(re.escape(t[pos:]))
    return re.compile("".join(parts), re.I)


def literal_len(m, ent):
    return len(PH.sub("", plain(m, ent["text"])).strip(" ·:%"))


def chunks(m, ent):
    """Các đoạn chữ cố định (tách tại biến, ** và xuống dòng), dùng để tìm trong mã prototype."""
    t = with_app(m, ent["text"])
    out = []
    for c in re.split(r"\{\w+\}|\*\*|\n", t):
        c = norm(c).strip(" ·:,.")
        if len(c.replace(" ", "")) >= 3:
            out.append(c)
    return out


def skeleton(m, ent):
    t = norm(plain(m, ent["text"]))
    t = PH.sub("#", t)
    return re.sub(r"\d+", "#", t).lower()
