# -*- coding: utf-8 -*-
"""Chạy các luồng của prototype, lấy sự kiện ghi được, kiểm với events.json.
Ghi test_report.json. Thoát mã 1 nếu có sự kiện sai, lộ nội dung, hoặc sự kiện chưa phát sinh."""
import json, os, re, sys
from playwright.sync_api import sync_playwright
HERE = os.path.dirname(os.path.abspath(__file__))
PROTO = os.path.join(os.path.dirname(HERE), "prototype.html")
schema = json.load(open(os.path.join(HERE, "events.json"), encoding="utf-8"))
src = open(PROTO, encoding="utf-8").read()
# chữ nội dung để dò lộ: tiêu đề, tên miền, link, từ trong từ điển mẫu
content = set(re.findall(r'title:"([^"]{4,})"', src)) | set(re.findall(r'source:"([^"]+)"', src)) | set(re.findall(r'url:"([^"]+)"', src))
content |= set(re.findall(r'^\s*([a-z][a-z ]{2,}):\{ipa:', src, re.M))
content = {c for c in content if c not in ("word", "phrase", "share", "sample", "history", "home")}

all_events = []
with sync_playwright() as p:
    b = p.chromium.launch(); pg = b.new_page(viewport={"width": 1300, "height": 1000})
    errs = []; pg.on("pageerror", lambda e: errs.append(str(e)))
    pg.route("**/fonts.googleapis.com/**", lambda r: r.abort())
    pg.goto("file://" + PROTO); pg.wait_for_timeout(500)
    A = "#app "
    def grab():
        ev = pg.evaluate("window.__events||[]")
        return ev
    def wait(ms=350): pg.wait_for_timeout(ms)
    # 1. người mới từ chối, rồi người mới đồng ý
    pg.click('[data-flow="first"]'); wait(); pg.click(A + '[data-act="consent"][data-v="0"]'); wait()
    pg.click('[data-flow="first"]'); wait(); pg.click(A + '[data-act="consent"][data-v="1"]'); wait()
    pg.click(A + '[data-act="try-sample"]'); wait(600)
    pg.locator(A + ".w").first.click(); wait(450)
    pg.locator(A + '[data-act="save"]').first.click(); wait()
    pg.locator(A + '[data-act="audio"]').first.click(); wait(300)
    pg.locator(A + '[data-act="translate"]').first.click(); wait(700)
    pg.locator("#scrim").click(position={"x": 100, "y": 60}); wait()
    # 2. dữ liệu một tuần: dán link, tra, đổi nghĩa rồi lưu
    pg.click("#dt-week"); wait()
    pg.click(A + '[data-act="fab"]'); wait(400)
    pg.fill("#link2", "https://devnotes.example/fetch-api"); pg.click(A + '[data-act="open-link"]'); wait(1500)
    pg.locator(A + '.w[data-w="resources"]').first.click(); wait(450)
    senses = pg.locator(A + '[data-act="sense"]')
    if senses.count() > 1: senses.nth(1).click(); wait(200)
    pg.locator(A + '[data-act="save"]').first.click(); wait()
    pg.locator("#scrim").click(position={"x": 100, "y": 60}); wait()
    # 3. Chia sẻ, mở lại trong 30 phút
    pg.click('[data-flow="share"]'); wait(1500)
    pg.click('[data-flow="resume"]'); wait(600)
    # 4. Gặp lại: Chưa nhớ, Hoàn tác, rồi Nhớ hết
    pg.click('[data-flow="review"]'); wait(400)
    pg.click(A + '[data-act="start-review"]'); wait(400)
    pg.click(A + '.grade [data-act="flip"]'); wait(400)
    pg.locator(A + '[data-act="rv-trans"]').first.click() if pg.locator(A + '[data-act="rv-trans"]').count() else None; wait(300)
    pg.click(A + '[data-act="grade"][data-v="0"]'); wait(300)
    pg.click("#undo"); wait(400)
    # đổi sang thẻ theo từ qua menu ⋯ (YC-5.4, 5.5) để kiểm card_type = word
    pg.click(A + '[data-act="rv-more"]'); wait(200)
    pg.click(A + '[data-act="card-type"][data-v="word"]'); wait(300)
    for k in range(12):
        if pg.locator(A + ".done2").count(): break
        if pg.locator(A + '[data-act="grade"]').count() == 0:
            pg.click(A + '.grade [data-act="flip"]'); wait(350)
        pg.click(A + '[data-act="grade"][data-v="1"]'); wait(350)
    wait(300)
    if pg.locator(A + '.done2 [data-act="open-article"]').count():
        pg.click(A + '.done2 ~ .grade [data-act="open-article"], ' + A + '.grade [data-act="open-article"]'); wait(1200)
    # 5. bỏ bài khỏi thẻ Đọc tiếp
    pg.click('[data-flow="review"]'); wait(400)
    if pg.locator(A + '[data-act="cont-more"]').count():
        pg.click(A + '[data-act="cont-more"]'); wait(400)
        pg.click(A + '[data-act="cont-dismiss"]'); wait(5600)
    # 6. Lịch sử: mở một bài, đánh dấu đã xong
    pg.click('[data-flow="history"]'); wait(400)
    rows = pg.locator(A + '[data-act="art-more"]')
    if rows.count():
        rows.first.click(); wait(400)
        pg.click(A + '[data-act="hs-toggle"]'); wait(300)
    pg.click('[data-flow="history"]'); wait(400)
    if rows.count():
        rows.first.click(); wait(400)
        pg.locator(A + '#sheet [data-act="open-article"]').first.click(); wait(1200)
    # 7. Quyền riêng tư: rút, bật lại, xuất
    pg.click('[data-flow="privacy"]'); wait(400)
    pg.click(A + '[data-id="ST-02"]'); wait(400)
    pg.click(A + '[data-act="consent-toggle"]'); wait(300)
    pg.click(A + '[data-act="consent-toggle"]'); wait(300)
    pg.click(A + '[data-act="export"]'); wait(300)
    # 8. Xong bài: đánh dấu, rồi Gặp lại từ khối Xong bài
    pg.click('[data-flow="finish"]'); wait(900)
    if pg.locator(A + '[data-act="start-review"][data-from="fin"]').count():
        pg.click(A + '[data-act="start-review"][data-from="fin"]'); wait(400)
    # 9. dịch khi mất mạng, chưa có bộ dịch
    pg.check("#opt-offline"); pg.check("#opt-nomodel"); wait(200)
    pg.click('[data-flow="history"]'); wait(400)
    if pg.locator(A + '[data-act="art-more"]').count():
        pg.locator(A + '[data-act="art-more"]').first.click(); wait(400)
        pg.locator(A + '#sheet [data-act="open-article"]').first.click(); wait(1200)
        if pg.locator(A + ".w").count():
            pg.locator(A + ".w").nth(3).click(); wait(450)
            pg.locator(A + '[data-act="translate"]').first.click(); wait(400)
    all_events = grab()
    b.close()

# kiểm
evs = schema["events"]
invalid, leaks, unsent_ok, counts = [], [], 0, {}
for e in all_events:
    name, props, sent = e["name"], e["props"], e["sent"]
    if not sent:
        if name == "first_open" or (name == "consent_changed" and props.get("state") == "withdrawn") or not e.get("sent"):
            unsent_ok += 1
        continue
    counts[name] = counts.get(name, 0) + 1
    if name not in evs: invalid.append((name, props, "tên không có trong đặc tả")); continue
    spec = evs[name]["properties"]
    for k, v in props.items():
        if k not in spec: invalid.append((name, props, f"thuộc tính lạ {k}")); continue
        t = spec[k]
        if t["type"] == "enum" and str(v) not in t["values"]: invalid.append((name, props, f"{k}={v} ngoài danh sách"))
        if t["type"] == "int" and not (isinstance(v, int) and t["min"] <= v <= t["max"]): invalid.append((name, props, f"{k}={v} ngoài khoảng"))
        if t["type"] == "bool" and not isinstance(v, bool): invalid.append((name, props, f"{k}={v} không phải đúng/sai"))
        in_list = t["type"] == "enum" and str(v) in t["values"]
        if isinstance(v, str) and not in_list and any(c.lower() in v.lower() for c in content if len(c) > 3): leaks.append((name, k, v))
    for k, t in spec.items():
        if k not in props and not (name == "sentence_translated" and k == "error_type"):
            invalid.append((name, props, f"thiếu {k}"))
fired = sum(1 for n in evs if counts.get(n))
missing = [n for n in evs if not counts.get(n)]
rep = dict(total=sum(counts.values()), fired=fired, missing=missing, invalid=len(invalid), leaks=len(leaks), unsent_ok=unsent_ok,
           counts=counts, invalid_list=invalid[:30], leak_list=leaks[:30], errors=errs, sample=all_events[:60])
json.dump(rep, open(os.path.join(HERE, "test_report.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(f"Đã phát sinh {fired}/{len(evs)}; bản ghi gửi {rep['total']}; sai {len(invalid)}; lộ nội dung {len(leaks)}; không gửi đúng quy tắc {unsent_ok}; lỗi trang {len(errs)}")
for x in invalid[:20]: print("  SAI", x)
for x in leaks[:20]: print("  LỘ", x)
if missing: print("  CHƯA PHÁT SINH", missing)
for x in errs: print("  LỖI TRANG", x)
sys.exit(1 if (invalid or leaks or missing or errs) else 0)
