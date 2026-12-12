# -*- coding: utf-8 -*-
"""Kiểm trang hệ thống thiết kế: không còn tên token, giá trị, chữ cũ của Phase 3;
mọi <code>tên</code> nhắc tới là token có thật hoặc mã có trong Bảng chữ."""
import re, json, os, sys, importlib.util
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
s = open(os.path.join(ROOT, "he-thong-thiet-ke.html"), encoding="utf-8").read()
start = s.index('<section id="polish">')
body = s[start:]
# bỏ phần ghi lịch sử thay đổi (được phép nhắc giá trị cũ)
cut = body.find('<section id="thay-doi">')
body_check = body[:cut] if cut > 0 else body
# phần Biểu tượng dùng tên biểu tượng, không phải token
a2 = body_check.find('<section id="bieu-tuong">'); b2 = body_check.find('</section>', a2)
if a2 > 0: body_check = body_check[:a2] + body_check[b2:]
# bảng "Vấn đề đã phát hiện" mô tả lỗi cũ, cũng được phép
a = body_check.find('<h3>Vấn đề đã phát hiện</h3>'); b = body_check.find('<h3>Đã thay đổi ở đâu</h3>')
if a > 0 and b > a: body_check = body_check[:a] + body_check[b:]
text = re.sub(r"<[^>]+>", " ", body_check)
OLD = [r"titleM\b", r"inkMuted", r"\bremember\b", r"#1F6F66", r"Còn \S+ thẻ", r"\bôn\b", r"cao 64\b", r"codeBg", r"Sẽ ôn", r"thẻ ôn", r"\brSheet\b", r"\brControl\b"]
errors = []
for o in OLD:
    for m in re.finditer(o, text):
        errors.append(f"còn giá trị cũ {o!r}: …{text[max(0, m.start()-40):m.end()+40].strip()}…")
tk = json.load(open(os.path.join(HERE, "tokens.json"), encoding="utf-8"))
names = set()
for grp in ("color", "type", "radius", "motion", "size", "space", "border", "elevation", "easing", "scrim", "hold"):
    names |= set(tk.get(grp, {}))
spec = importlib.util.spec_from_file_location("c", os.path.join(ROOT, "copy", "copy_source.py"))
c = importlib.util.module_from_spec(spec); spec.loader.exec_module(c)
keys = {e["key"] for e in c.E}
for code in set(re.findall(r"<code>([a-z][A-Za-z0-9]+)</code>", body_check)):
    if code not in names and code not in keys and code not in {"build_tokens", "check_tokens", "light", "dark", "sepia"}:
        errors.append(f"<code>{code}</code> không phải token hay mã Bảng chữ")
print(f"Hệ thống thiết kế: {len(errors)} lỗi")
for e in errors[:40]: print("  ", e)
sys.exit(1 if errors else 0)
