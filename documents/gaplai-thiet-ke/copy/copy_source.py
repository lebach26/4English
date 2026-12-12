# -*- coding: utf-8 -*-
"""Nguồn duy nhất cho câu chữ giao diện Gaplai (P1-7).

Sửa chữ ở đây, rồi chạy build_copy.py để sinh trang Bảng chữ và app_vi.arb,
và check_copy.py để so với high-fidelity và prototype.

Quy ước trong chữ:
  {app}      tên ứng dụng, thay khi sinh (tên tạm, quyết định #64)
  {ten}      biến lúc chạy, khai báo trong v={...}
  **chữ**    phần in đậm (trong ARB bỏ dấu **, ghi vào x-emphasis)
  \n         xuống dòng có chủ ý
"""

APP = "Gaplai"
VERSION = "0.1"

SCREENS = [
    ("COMMON", "Chung", "Dùng ở nhiều màn"),
    ("OB-01", "Giới thiệu và xin đồng ý", "Lần mở đầu tiên"),
    ("OB-02", "Hướng dẫn mở bài", "Lần mở đầu tiên"),
    ("HM-01", "Hôm nay", "Thanh dưới"),
    ("LN-01", "Mở bài", "Tấm trượt từ nút +"),
    ("EN-01", "Đang mở bài", "Toàn màn"),
    ("RD-01", "Đọc, chế độ đọc", "Toàn màn"),
    ("FIN", "Khối Xong bài", "Cuối bài trong RD-01"),
    ("RD-02", "Đọc trang gốc", "Toàn màn"),
    ("RD-03", "Hiển thị", "Tấm trượt từ nút Aa"),
    ("LK-01", "Bảng tra", "Tấm trượt trên RD-01"),
    ("LK-02", "Tra nhanh từ ứng dụng khác", "Android, hộp nổi"),
    ("LK-03", "Tải bộ dịch câu", "Hộp thoại"),
    ("RV-01", "Gặp lại", "Toàn màn"),
    ("RV-02", "Kết thúc lượt Gặp lại", "Toàn màn"),
    ("VB-01", "Sổ từ", "Thanh dưới"),
    ("VB-02", "Chi tiết mục từ", "Màn đẩy vào"),
    ("VB-03", "Sửa câu gốc", "Tấm trượt"),
    ("HS-01", "Lịch sử", "Thanh dưới"),
    ("HS-02", "Chi tiết bài", "Tấm trượt từ ⋯"),
    ("ST-01", "Cài đặt", "Màn đẩy vào"),
    ("ST-02", "Quyền riêng tư", "Màn đẩy vào"),
    ("ST-03", "Giới thiệu và nguồn dữ liệu", "Màn đẩy vào"),
    ("ST-04", "Chính sách quyền riêng tư", "Màn đẩy vào"),
    ("DL-01", "Xóa toàn bộ dữ liệu", "Hộp thoại hai bước"),
    ("SX-01", "Tiện ích chia sẻ", "iPhone, trang tính hệ thống"),
    ("SYS", "Ngoài ứng dụng", "Hệ điều hành, cửa hàng"),
    ("CSV", "Tệp xuất sổ từ", "Tệp CSV"),
    ("FMT", "Mẫu định dạng", "Ghép từ dữ liệu"),
]

KINDS = {
    # mã: (tên hiển thị, giới hạn mặc định tính bằng ký tự)
    "title": ("Tiêu đề", 24),
    "label": ("Nhãn", 28),
    "tab": ("Tab", 9),
    "button": ("Nút", 22),
    "link": ("Nút chữ", 32),
    "body": ("Nội dung", 170),
    "hint": ("Gợi ý", 120),
    "error": ("Lỗi", 100),
    "toast": ("Thông báo nhanh", 56),
    "snack": ("Thanh Hoàn tác", 64),
    "a11y": ("Trình đọc màn hình", None),
    "format": ("Mẫu định dạng", None),
    "system": ("Hệ thống", None),
    "file": ("Tệp", None),
    "legal": ("Văn bản pháp lý", None),
}

STATUS = {
    "giữ": "Giống nhau ở high-fidelity và prototype",
    "thống nhất": "Hai nguồn khác nhau; đã chọn một bản",
    "sửa": "Đổi để đúng quyết định hoặc yêu cầu đã chốt",
    "mới": "Viết từ requirements; chưa có trong thiết kế",
}

E = []


def e(key, scr, kind, text, ctx, max=None, v=None, req=None, st="giữ", note=None, legal=False, src=None, alt=None):
    E.append(dict(key=key, scr=scr, kind=kind, text=text, ctx=ctx, max=max, v=v or {},
                  req=req, st=st, note=note, legal=legal, src=src, alt=alt or []))


N = lambda ex: ("int", ex)          # biến số
S = lambda ex: ("String", ex)       # biến chữ

# ---------------------------------------------------------------- Chung
e("navToday", "COMMON", "tab", "Hôm nay", "Nhãn thanh dưới, mục 1", req="YC-8.0")
e("navVocab", "COMMON", "tab", "Sổ từ", "Nhãn thanh dưới, mục 2", req="YC-8.0")
e("navHistory", "COMMON", "tab", "Lịch sử", "Nhãn thanh dưới, mục 3", req="YC-8.0")
e("fabLabel", "COMMON", "button", "Mở bài", "Chữ trên nút nổi dạng có chữ, cho tới khi người dùng tự mở bài đầu tiên", max=10, req="YC-8.1, #61")
e("fabA11y", "COMMON", "a11y", "Mở bài mới", "Nhãn trình đọc màn hình của nút nổi", req="YC-8.1")
e("commonUndo", "COMMON", "link", "Hoàn tác", "Nút chữ trên thanh Hoàn tác", max=10, req="YC-5.13, YC-8.5")
e("commonCancel", "COMMON", "button", "Hủy", "Nút hủy trong hộp thoại, tấm trượt", max=10)
e("commonRetry", "COMMON", "button", "Thử lại", "Thử lại sau lỗi", max=12)
e("commonLater", "COMMON", "button", "Để sau", "Hoãn một việc không bắt buộc", max=12)
e("commonSave", "COMMON", "button", "Lưu", "Lưu từ, lưu câu đã sửa", max=12)
e("commonOpenSample", "COMMON", "link", "Mở bài mẫu", "Lối mở bài mẫu ở Hôm nay, tấm Mở bài, Sổ từ trống", req="YC-1.13, YC-8.9")
e("commonTranslate", "COMMON", "button", "Dịch câu", "Nút dịch câu ở bảng tra và mặt sau thẻ", max=14, req="YC-3.1")
e("commonContinue", "COMMON", "button", "Đọc tiếp", "Nút mở lại bài đang đọc, đúng vị trí", max=14, req="YC-8.2")
e("commonOffline", "COMMON", "label", "Ngoại tuyến", "Nhãn nhỏ cạnh ngày ở Hôm nay khi mất mạng", max=14, req="YC-2.6, YC-5.11")
e("a11yBack", "COMMON", "a11y", "Quay lại", "Nút mũi tên quay lại")
e("a11yClose", "COMMON", "a11y", "Đóng", "Nút ✕ (tấm trượt, màn kết thúc Gặp lại), vạch nắm của tấm trượt")
e("a11ySettings", "COMMON", "a11y", "Cài đặt", "Nút bánh răng ở Hôm nay")
e("a11yPlay", "COMMON", "a11y", "Phát âm {word}", "Nút phát âm ở bảng tra, mặt sau thẻ, Chi tiết mục từ", v={"word": S("negotiate")}, req="YC-2.7")
e("a11yAudioUnavailable", "COMMON", "a11y", "Không phát được âm thanh", "Nút phát âm khi không có gói âm thanh và máy không có giọng đọc", st="mới", req="YC-2.7")
e("audioNoVoice", "COMMON", "toast", "Máy chưa có giọng đọc tiếng Anh. Cài trong Cài đặt của máy, mục giọng nói.", "Chạm nút phát âm khi không có gói âm thanh cho từ và máy không có giọng tiếng Anh", max=90, req="YC-2.7", st="mới")
e("a11yMoreArticle", "COMMON", "a11y", "Tùy chọn bài", "Nút ⋯ trên hàng bài ở Lịch sử")
e("navA11y", "COMMON", "a11y", "Điều hướng chính", "Nhãn của thanh dưới", src="proto")
e("sheetGrowA11y", "COMMON", "a11y", "Mở rộng hoặc thu gọn bảng tra", "Vạch nắm của bảng tra (50% ↔ 90%)", src="proto", req="YC-2.9")

# ---------------------------------------------------------------- OB-01
e("ob1Headline", "OB-01", "title", "Đọc bài bạn thích.\nNhớ từ bạn gặp.", "Tiêu đề lớn, hai dòng", max=40, req="YC-7.1")
e("ob1LocalTitle", "OB-01", "label", "Dữ liệu học tập nằm trên máy.", "Ý 1, câu đậm", max=40, req="YC-6.1", legal=True)
e("ob1LocalBody", "OB-01", "body", "Sổ từ, lịch Gặp lại và bài đã đọc chỉ lưu trên điện thoại này.", "Ý 1, câu thường", req="YC-6.1", legal=True, st="thống nhất",
  note="High-fidelity ghi \"không rời điện thoại\", prototype ghi \"chỉ lưu trên điện thoại này\": chọn bản sau vì nói đúng điều xảy ra. \"lịch ôn\" đổi thành \"lịch Gặp lại\" theo #67.")
e("ob1ConsentTitle", "OB-01", "label", "Cho phép gửi sự kiện sử dụng?", "Ý 2, câu đậm", max=40, req="YC-6.1", legal=True)
e("ob1ConsentBody", "OB-01", "body", "Ví dụ “đã lưu một từ”, “đã xong một lượt Gặp lại”. Không kèm nội dung bài, câu, từ hay link.", "Ý 2, câu thường", req="YC-6.1, YC-9.2", legal=True, st="sửa",
  note="High-fidelity còn ghi \"đã xong phiên ôn\" (trái #67).")
e("ob1ConsentNote", "OB-01", "body", "Từ chối vẫn dùng đủ mọi tính năng. Đổi ý bất cứ lúc nào trong Cài đặt.", "Ý 3", req="YC-6.2, YC-6.4", legal=True, st="thống nhất",
  note="Prototype đảo thứ tự hai câu; giữ thứ tự của high-fidelity.")
e("ob1Agree", "OB-01", "button", "Đồng ý gửi sự kiện", "Nút trên, cùng kiểu và cỡ với nút từ chối", max=22, req="YC-6.1", legal=True)
e("ob1Decline", "OB-01", "button", "Không đồng ý", "Nút dưới, cùng kiểu và cỡ với nút đồng ý", max=22, req="YC-6.1", legal=True)
e("ob1Policy", "OB-01", "link", "Đọc chính sách quyền riêng tư", "Nút chữ dưới hai nút, mở ST-04", req="YC-6.6", legal=True)
e("ob1A11y", "OB-01", "a11y", "Giới thiệu và xin đồng ý", "Tên màn cho trình đọc màn hình")
e("reconsentTitle", "OB-01", "title", "Chính sách quyền riêng tư đã thay đổi", "Màn đồng ý rút gọn, khi bản chính sách mới đổi loại dữ liệu gửi đi", max=40, req="YC-6.11", legal=True, st="mới")
e("reconsentBody", "OB-01", "body", "Bản {policy} thay đổi những gì ứng dụng gửi đi khi bạn đồng ý:", "Câu dẫn trước danh sách thay đổi; danh sách lấy từ phần \"Thay đổi\" của chính sách", v={"policy": S("1.1")}, req="YC-6.11", legal=True, st="mới")
e("reconsentNote", "OB-01", "body", "Bạn chọn lại để tiếp tục. Từ chối vẫn dùng đủ mọi tính năng.", "Dưới danh sách; hai nút dùng lại ob1Agree, ob1Decline", req="YC-6.11, YC-6.2", legal=True, st="mới")
e("obStepA11y", "OB-01", "a11y", "Bước {step} trên 2", "Hai chấm chỉ bước ở OB-01, OB-02", v={"step": N(1)}, src="proto")

# ---------------------------------------------------------------- OB-02
e("ob2Skip", "OB-02", "link", "Bỏ qua", "Góc trên phải; về Hôm nay ở trạng thái người mới", max=10, req="YC-7.1")
e("ob2Title", "OB-02", "title", "Mở bài từ bất kỳ đâu", "Tiêu đề màn", req="YC-7.3")
e("ob2Body", "OB-02", "body", "Đang đọc trên trình duyệt, Facebook hay Zalo? Bấm **Chia sẻ**, rồi chọn {app}.", "Câu dẫn dưới tiêu đề", req="YC-7.3", st="thống nhất",
  note="Prototype ghi \"Chrome\"; dùng \"trình duyệt\" của high-fidelity vì đúng cho cả Safari.")
e("ob2TabAndroid", "OB-02", "tab", "Android", "Nút chọn minh họa", req="YC-7.3")
e("ob2TabIos", "OB-02", "tab", "iPhone", "Nút chọn minh họa", req="YC-7.3")
e("ob2Step1", "OB-02", "body", "**Bấm Chia sẻ** ở ứng dụng bạn đang đọc.", "Bước 1, chung hai nền tảng", max=60, req="YC-7.3", st="thống nhất")
e("ob2AndroidStep2", "OB-02", "body", "**Chọn {app}.** Bài mở ngay ở chế độ đọc.", "Bước 2, Android", max=60, req="YC-1.1")
e("ob2AndroidStep3", "OB-02", "body", "**Chạm một từ** để xem nghĩa và lưu.", "Bước 3, Android", max=60)
e("ob2IosStep2", "OB-02", "body", "**Chọn {app}.** Bài được thêm vào Đang đọc.", "Bước 2, iPhone", max=60, req="YC-1.1", src="proto")
e("ob2IosStep3", "OB-02", "body", "**Mở {app}** để đọc. Bài chờ ở thẻ Đọc tiếp.", "Bước 3, iPhone", max=60, req="YC-1.1, YC-8.9", st="thống nhất", src="proto",
  note="Prototype ghi \"Mở Gaplai để đọc.\"; thêm nửa sau cho khớp SX-01.")
e("ob2AndroidTip", "OB-02", "hint", "Bạn cũng có thể chọn chữ rồi chọn “Tra bằng {app}”.", "Dòng phụ dưới các bước, chỉ Android", req="YC-1.12", src="proto",
  note="Chỉ có ở prototype. High-fidelity chưa vẽ dòng này.")
e("ob2Missing", "OB-02", "link", "Không thấy {app} trong danh sách?", "Nút chữ mở phần trợ giúp", max=36, req="YC-7.3", st="thống nhất",
  note="Prototype ghi \"Không thấy ứng dụng\"; dùng tên ứng dụng như high-fidelity.")
e("ob2MissingIos", "OB-02", "hint", "Trong bảng Chia sẻ, kéo hàng ứng dụng sang phải, chọn “Thêm”, rồi bật {app}.", "Trợ giúp, iPhone", req="YC-7.3", src="proto")
e("ob2MissingAndroid", "OB-02", "hint", "Kéo hàng ứng dụng sang phải hoặc chọn “Thêm”. Với menu chọn chữ, mục có thể nằm trong dấu ⋮.", "Trợ giúp, Android", req="YC-7.3", src="proto")
e("ob2TrySample", "OB-02", "button", "Thử với bài mẫu", "Nút chính cuối màn", req="YC-7.4")
e("ob2A11y", "OB-02", "a11y", "Hướng dẫn mở bài", "Tên màn cho trình đọc màn hình")
e("ob2PlatformA11y", "OB-02", "a11y", "Chọn loại máy", "Nhóm nút Android, iPhone", st="thống nhất", note="Prototype ghi \"Nền tảng\".")
e("ob2IllustrationA11y", "OB-02", "a11y", "Minh họa bảng Chia sẻ", "Hình minh họa", src="proto")

# ---------------------------------------------------------------- HM-01
e("homeTitle", "HM-01", "title", "Hôm nay", "Tiêu đề màn", max=16, req="YC-8.1")
e("homeDateWelcomeBack", "HM-01", "label", "{date} · Chào bạn quay lại", "Dòng ngày khi người dùng mở lại sau từ 3 ngày; không nói đã vắng bao lâu", max=44,
  v={"date": S("Thứ Hai, 19 tháng 10")}, req="YC-8.10")
e("continueOverline", "HM-01", "label", "Đọc tiếp", "Nhãn chữ hoa trên thẻ Đọc tiếp", max=16, req="YC-8.9")
e("continueMoreA11y", "HM-01", "a11y", "Tùy chọn thẻ Đọc tiếp", "Nút ⋯ trên thẻ", req="YC-8.9")
e("continueStoppedHere", "HM-01", "label", "Bạn dừng ở đây", "Nhãn nhỏ trên câu tại vị trí đọc", max=26, req="YC-8.9")
e("continueStoppedHereAway", "HM-01", "label", "Lần trước bạn dừng ở đây", "Như trên, khi đang ở trạng thái đón người quay lại", max=26, req="YC-8.10", src="hifi",
  note="Chỉ có ở high-fidelity.")
e("continueFirstSentence", "HM-01", "label", "Câu đầu bài", "Nhãn nhỏ khi bài chưa đọc", max=26, req="YC-8.9")
e("continueStart", "HM-01", "button", "Bắt đầu đọc", "Nút trên thẻ khi bài chưa đọc", max=22, req="YC-8.9")
e("continueMenuDismiss", "HM-01", "label", "Không đọc tiếp bài này", "Mục menu ⋯", max=30, req="YC-8.9")
e("continueMenuDismissHint", "HM-01", "hint", "Bài rời thẻ Đọc tiếp, vẫn nằm trong Lịch sử", "Dòng phụ của mục trên", max=60, req="YC-8.9", src="proto")
e("continueMenuHistory", "HM-01", "label", "Xem các bài khác trong Lịch sử", "Mục menu ⋯ thứ hai", max=34, src="proto")
e("continueDismissedSnack", "HM-01", "snack", "Đã bỏ khỏi Đọc tiếp. Bài vẫn ở Lịch sử.", "Thanh Hoàn tác sau khi bỏ bài khỏi thẻ", req="YC-8.9, YC-8.5", src="proto")
e("homeInviteTitle", "HM-01", "title", "Đọc gì hôm nay?", "Chỗ của thẻ Đọc tiếp khi không có bài thỏa điều kiện", req="YC-8.9")
e("homeInviteBodyFab", "HM-01", "body", "Đang đọc trên trình duyệt hay mạng xã hội? Bấm **Chia sẻ**, chọn {app}. Có link thì bấm nút + để dán.", "Lời mời mở bài, cài đặt Mở bài nhanh là nút nổi", req="YC-8.9, YC-8.6", st="thống nhất",
  note="Prototype có câu khác; giữ bản của high-fidelity.")
e("homeInviteBodyField", "HM-01", "body", "Đang đọc trên trình duyệt hay mạng xã hội? Bấm **Chia sẻ**, chọn {app}. Có link thì dán vào ô Mở bài.", "Lời mời mở bài, cài đặt Mở bài nhanh là ô dán link", req="YC-8.9, YC-8.6", st="thống nhất",
  note="Viết lại theo giọng của bản nút nổi; prototype ghi \"Dán link ở dưới\".")
e("homeNewUserLead", "HM-01", "body", "Gặp lại bằng chính câu bạn đã đọc, khoảng 2 phút mỗi ngày.", "Người mới: câu dưới minh họa \"Từ bạn lưu hôm nay\"", req="YC-8.1", src="hifi",
  note="Chỉ có ở high-fidelity.")
e("homeNewUserCard", "HM-01", "body", "Từ bạn **lưu** hôm nay, ngày mai bạn sẽ gặp lại.", "Người mới: câu minh họa chữ có chân, \"lưu\" mang dấu tô; thay khối Gặp lại khi chưa có từ nào", max=60, req="YC-8.1")
e("homeNewUserHintFab", "HM-01", "hint", "**Bài của bạn:** đang đọc trên trình duyệt, bấm Chia sẻ, chọn {app}. Có link thì bấm **Mở bài**.", "Người mới, dòng hướng dẫn cuối màn, cài đặt nút nổi", max=130, req="YC-8.1", st="thống nhất",
  note="Prototype có câu khác; giữ bản của high-fidelity vì nhắc đúng chữ trên nút nổi có chữ.")
e("homeNewUserHintField", "HM-01", "hint", "**Bài của bạn:** đang đọc trên trình duyệt, bấm Chia sẻ, chọn {app}. Có link thì dán vào ô Mở bài.", "Như trên, cài đặt ô dán link", max=130, req="YC-8.1, YC-8.6", st="mới")
e("reviewTitle", "HM-01", "title", "Gặp lại {n} từ", "Tiêu đề khối Gặp lại; n là số thẻ của lượt sắp mở, tối đa 20", max=18, v={"n": N(5)}, req="YC-5.14, YC-8.1")
e("reviewDuration", "HM-01", "label", "khoảng {minutes} phút", "Thời lượng ước tính, bên phải tiêu đề khối", max=16, v={"minutes": N(2)}, req="YC-8.1",
  note="Số phút = số từ × 25 giây, làm tròn lên, tối thiểu 1.")
e("reviewMore", "HM-01", "label", "và {n} từ nữa", "Sau tối đa 3 viên từ", max=18, v={"n": N(2)}, req="YC-8.1")
e("reviewSources", "HM-01", "label", "từ {n} bài bạn đã đọc", "Cạnh hàng ô chữ cái của các bài", max=30, v={"n": N(3)}, req="YC-8.1")
e("reviewStart", "HM-01", "button", "Bắt đầu", "Nút viền dạng gọn của khối Gặp lại", max=12, req="YC-8.1, #80")
e("reviewNone", "HM-01", "body", "Hôm nay chưa có từ nào cần gặp lại.", "Khối Gặp lại thu thành một dòng khi không có thẻ đến hạn", max=60, req="YC-8.1, YC-5.10")
e("reviewAllDone", "HM-01", "body", "Hôm nay đã gặp lại hết. Từ lưu hôm nay sẽ gặp lại từ ngày mai.", "Như trên, sau khi người dùng đã xong mọi lượt trong ngày", max=80, req="YC-5.10", src="proto",
  note="Chỉ có ở prototype.")
e("homeTimeA11y", "HM-01", "a11y", "Gặp lại {n} từ, khoảng {minutes} phút", "Nhãn gộp của khối Gặp lại cho trình đọc màn hình", v={"n": N(5), "minutes": N(2)}, st="mới")

# ---------------------------------------------------------------- LN-01
e("openSheetTitle", "LN-01", "title", "Mở bài", "Tiêu đề tấm trượt", req="YC-8.1")
e("linkPlaceholder", "LN-01", "hint", "Dán link bài báo, blog, truyện", "Chữ mờ trong ô dán link", max=34, req="YC-1.3")
e("linkFieldA11y", "LN-01", "a11y", "Link bài cần mở", "Nhãn ô dán link")
e("linkPaste", "LN-01", "link", "Dán", "Nút trong ô khi ô trống", max=6, req="YC-1.3")
e("linkOpen", "LN-01", "link", "Mở", "Nút trong ô khi có chữ; nút bên cạnh gợi ý link", max=6, req="YC-1.3, YC-1.4")
e("linkClear", "LN-01", "link", "Xóa", "Nút trong ô khi đang báo lỗi", max=6, req="YC-1.3")
e("clipboardLabel", "LN-01", "label", "Link vừa sao chép", "Nhãn nhỏ của gợi ý link trong bộ nhớ tạm", max=24, req="YC-1.4")
e("openSheetShareHint", "LN-01", "hint", "Đang đọc trên trình duyệt? Bấm **Chia sẻ**, chọn {app}. Không cần sao chép link.", "Dòng hướng dẫn trong tấm trượt", req="YC-8.1", st="thống nhất",
  note="Prototype có câu dài hơn; giữ bản của high-fidelity.")
e("linkErrorInvalid", "LN-01", "error", "Đây không phải link. Link thường bắt đầu bằng https://", "Dưới ô, khi chuỗi dán vào không phải link", req="YC-1.3")
e("linkErrorUnsupported", "LN-01", "error", "Chưa hỗ trợ {type}. Hiện chỉ mở được trang web.", "Dưới ô, khi link trỏ tới PDF, video, ảnh", v={"type": S("PDF")}, req="YC-1.7", src="proto",
  note="type là một trong: PDF, video, ảnh.")
e("linkErrorOffline", "LN-01", "error", "Không có mạng. Mở lại khi có mạng; bài đã đọc trước đó vẫn đọc được.", "Dưới ô, khi mở link mới lúc mất mạng", req="YC-1.9", src="proto")
e("shareNoLink", "LN-01", "error", "Không tìm thấy link trong nội dung được chia sẻ.", "Thông báo khi đoạn chữ được chia sẻ không chứa link (Android)", req="YC-1.2", st="mới")

# ---------------------------------------------------------------- EN-01
e("loadingReader", "EN-01", "label", "Đang mở bài ở chế độ đọc…", "Dưới khung xương", max=34, req="NFR-3")
e("loadingReopen", "EN-01", "label", "Đang mở lại bài…", "Khi link đã có trong lịch sử", max=34, req="YC-10.4", src="proto")
e("loadingCancelA11y", "EN-01", "a11y", "Hủy mở bài", "Nút ✕ góc trên", st="mới")
e("openErrorUnreachable", "EN-01", "error", "Không mở được trang này. Trang không phản hồi hoặc đang chặn truy cập từ ứng dụng.", "Có mạng nhưng cả bộ tải lẫn trang gốc đều không mở được (hết giờ, từ chối kết nối, lỗi máy chủ)", max=100, req="YC-1.6", st="mới",
  note="Duyệt 16/10/2026. Chỉ báo \"Không có mạng\" (linkErrorOffline) khi máy thật sự mất mạng.")
e("openErrorInsecure", "EN-01", "error", "Không mở được trang này vì kết nối không an toàn. Mạng bạn đang dùng có thể đang chặn hoặc can thiệp vào trang.", "Lỗi chứng chỉ, bắt tay TLS (thường gặp ở mạng công ty có bộ lọc); không có Thử lại", max=120, req="YC-1.6", st="mới",
  note="Duyệt 16/10/2026.")
e("openErrorInBrowser", "EN-01", "link", "Mở bằng trình duyệt", "Nút chữ đi kèm hai lỗi trên", max=32, req="YC-1.6", st="mới",
  note="Duyệt 16/10/2026.")
e("slowTitle", "EN-01", "title", "Trang này mở lâu hơn bình thường", "Sau 8 giây chưa có bài", max=40, req="NFR-3")
e("slowBody", "EN-01", "body", "Có thể do mạng chậm hoặc trang nặng. Bạn có thể chờ thêm, thử lại, hoặc mở trang gốc.", "Dưới tiêu đề", req="YC-1.6")
e("slowOpenOriginal", "EN-01", "button", "Mở trang gốc", "Nút phụ, cạnh Thử lại", max=16, req="YC-1.6")

# ---------------------------------------------------------------- RD-01
e("readerDisplayA11y", "RD-01", "a11y", "Hiển thị", "Nút Aa trên thanh trên", req="YC-1.11")
e("articleMeta", "RD-01", "label", "{source} · {minutes} phút đọc", "Dòng nguồn dưới tiêu đề bài; cũng dùng trên thẻ Đọc tiếp", max=40,
  v={"source": S("worknotes.example"), "minutes": N(4)}, req="YC-1.5",
  note="Là thời gian đọc ước tính của cả bài, không phải số phút đã đọc (YC-10.2 cấm số phút đã đọc).")
e("sampleSourceName", "RD-01", "label", "Bài mẫu", "Tên nguồn của bài mẫu, thay cho tên miền", max=16, req="YC-1.13")
e("coachTapWord", "RD-01", "hint", "Chạm vào một từ để xem nghĩa, rồi bấm Lưu.", "Gợi ý tại chỗ trên bài mẫu, chỉ hiện một lần", max=50, req="YC-7.4")
e("coachDismiss", "RD-01", "hint", "Chạm bất kỳ đâu để ẩn", "Dòng nhỏ trong gợi ý", max=30, req="YC-7.4", src="hifi")
e("imageOffline", "RD-01", "label", "Ảnh không tải được khi mất mạng", "Trong khung ảnh giữ chỗ", max=40, req="YC-1.5a", src="proto")
e("embedHidden", "RD-01", "label", "{kind} trong bài không hiển thị ở chế độ đọc", "Dòng thay cho video, khung nhúng, biểu mẫu; kèm nút Mở trang gốc", max=60,
  v={"kind": S("Video")}, req="YC-1.5a", src="proto", note="kind là một trong: Video, Nội dung nhúng, Biểu mẫu.")
e("embedOpenOriginal", "RD-01", "link", "Mở trang gốc", "Nút chữ sau dòng trên", req="YC-1.5a")
e("srParagraphHint", "RD-01", "a11y", "Chạm hai lần để chọn từ cần tra.", "Gợi ý trợ năng (hint) của mỗi đoạn văn khi bật TalkBack, VoiceOver", req="NFR-10, P1-4", st="mới")
e("srLookupAction", "RD-01", "a11y", "Tra từ trong đoạn này", "Tên thao tác mặc định và thao tác tùy chỉnh của đoạn văn (Android: onTapHint và menu thao tác TalkBack; iOS: custom action trong rotor)", req="P1-4", st="mới")
e("srParagraphSaved", "RD-01", "a11y", "Đoạn này có {n} từ đã lưu.", "Đọc sau nội dung đoạn khi đoạn có từ đang được tô", v={"n": N(2)}, req="YC-2.10, P1-4", st="mới")
e("srSavedChip", "LK-01", "a11y", "{word}, đã lưu", "Nhãn viên từ đã lưu trong danh sách chọn từ", v={"word": S("negotiate")}, req="P1-4", st="mới")
e("srBackToWords", "LK-01", "link", "Chọn từ khác", "Nút chữ ở đầu bảng tra khi mở từ danh sách chọn từ", max=16, req="P1-4", st="mới")
e("codeBlockA11y", "RD-01", "a11y", "Khối mã", "Khung khối mã cuộn ngang; không tra từ trong khung", req="YC-1.5a", src="proto")

# ---------------------------------------------------------------- Xong bài
e("finTitle", "FIN", "title", "Xong bài", "Tiêu đề khối khi bài đã đọc xong", req="YC-10.12")
e("finTitleEnd", "FIN", "title", "Hết bài", "Tiêu đề khối khi tới cuối mà chưa đủ 90%", src="proto", req="YC-10.3")
e("finMarkDone", "FIN", "button", "Đánh dấu đã đọc xong", "Nút trong khối Hết bài", max=22, req="YC-10.3", src="proto",
  note="HS-02 dùng bản ngắn \"Đánh dấu đã xong\" vì nút chỉ rộng nửa màn.")
e("finMet", "FIN", "body", "Trong bài này bạn gặp lại {n} từ đã lưu:", "Trước các viên từ đã lưu xuất hiện trong bài", max=50, v={"n": N(3)}, req="YC-10.12")
e("finNew", "FIN", "body", "Lưu thêm {n} từ mới:", "Trước các viên từ vừa lưu trong lần đọc này", max=30, v={"n": N(1)}, req="YC-10.12")
e("finReview", "FIN", "button", "Gặp lại {n} từ · {minutes} phút", "Nút chính khi có thẻ đến hạn", max=28, v={"n": N(5), "minutes": N(2)}, req="YC-10.12")
e("finOpenNew", "FIN", "button", "Mở bài mới", "Nút phụ; thành nút chính khi không có thẻ đến hạn", max=22, req="YC-10.12")
e("finHome", "FIN", "button", "Về Hôm nay", "Nút phụ khi không có thẻ đến hạn", max=22, req="YC-10.12")

# ---------------------------------------------------------------- RD-02
e("originalSource", "RD-02", "label", "{domain} · Trang gốc", "Thanh trên", max=40, v={"domain": S("news.example")}, req="YC-1.6")
e("originalBanner", "RD-02", "body", "Trang này không mở được ở chế độ đọc. Chọn chữ để tra; từ đã lưu chưa được tô ở đây.", "Dải thông báo đầu trang", req="YC-1.6, YC-2.10", st="thống nhất",
  note="Prototype có câu dài hơn bắt đầu bằng \"Đang xem trang gốc.\"; giữ bản của high-fidelity.")
e("originalReaderAvailable", "RD-02", "body", "Trang này đọc được ở chế độ đọc: tô từ đã lưu, đọc được khi mất mạng.", "Thay dải thông báo khi tách được bài từ trang đang hiện (sau khi trang chạy JavaScript hoặc người dùng tự qua thử thách)", max=100, req="YC-1.5, YC-1.6", st="mới",
  note="Duyệt 16/10/2026. Chỉ chuyển khi người dùng bấm originalSwitchToReader.")
e("originalSwitchToReader", "RD-02", "link", "Chuyển sang chế độ đọc", "Nút chữ đi kèm dòng trên", max=32, req="YC-1.5", st="mới",
  note="Duyệt 16/10/2026.")
e("originalBannerCloseA11y", "RD-02", "a11y", "Đóng thông báo", "Nút ✕ của dải thông báo", st="mới")
e("originalExternalA11y", "RD-02", "a11y", "Mở trong trình duyệt", "Nút ↗ trên thanh trên", st="mới")
e("selectionLookup", "RD-02", "system", "Tra từ", "Mục thêm vào menu chọn chữ của trang gốc; \"Sao chép\", \"Chọn hết\" là chữ của hệ điều hành", max=10, req="YC-1.6")

# ---------------------------------------------------------------- RD-03
e("displayTitle", "RD-03", "title", "Hiển thị", "Tiêu đề tấm trượt", req="YC-1.11")
e("displayDone", "RD-03", "link", "Xong", "Nút chữ góc trên phải", max=8, src="hifi")
e("displayFontSize", "RD-03", "label", "Cỡ chữ · {size}", "Nhãn thanh trượt cỡ chữ", max=20, v={"size": N(18)}, req="YC-1.11", st="thống nhất",
  note="Prototype ghi \"Cỡ chữ: 18\"; dùng dấu chấm giữa như high-fidelity.")
e("displaySmallerA11y", "RD-03", "a11y", "Chữ nhỏ hơn", "Đầu trái thanh trượt", src="proto")
e("displayLargerA11y", "RD-03", "a11y", "Chữ lớn hơn", "Đầu phải thanh trượt", src="proto")
e("displayFont", "RD-03", "label", "Kiểu chữ", "Nhãn nhóm", req="YC-1.11")
e("fontSerif", "RD-03", "label", "Có chân · Literata", "Lựa chọn 1 (mặc định)", max=24, st="thống nhất", note="Prototype ghi \"Có chân (Literata)\".")
e("fontSans", "RD-03", "label", "Không chân · Be Vietnam Pro", "Lựa chọn 2", max=28, st="thống nhất", note="Prototype chỉ ghi \"Không chân\".")
e("displayBg", "RD-03", "label", "Nền đọc", "Nhãn nhóm", req="YC-1.11")
e("bgSystem", "RD-03", "label", "Theo máy", "Lựa chọn nền 1 (mặc định)", max=10)
e("bgLight", "RD-03", "label", "Trắng", "Lựa chọn nền 2", max=10, req="YC-1.11", note="Prototype thiếu lựa chọn này; đã thêm.")
e("bgSepia", "RD-03", "label", "Kem", "Lựa chọn nền 3", max=10)
e("bgDark", "RD-03", "label", "Tối", "Lựa chọn nền 4", max=10)

# ---------------------------------------------------------------- LK-01
e("lookupA11y", "LK-01", "a11y", "Bảng tra: {word}", "Tên tấm trượt cho trình đọc màn hình", v={"word": S("negotiate")})
e("lookupSensesA11y", "LK-01", "a11y", "Chọn nghĩa để lưu", "Nhóm các nghĩa (radio)", req="YC-2.1", src="proto")
e("lookupSave", "LK-01", "button", "Lưu", "Nút chính của bảng tra", max=10, req="YC-4.1")
e("lookupSaved", "LK-01", "button", "Đã lưu", "Sau khi lưu; chạm lần nữa để bỏ lưu", max=10, req="YC-4.6")
e("lookupSavedA11yHint", "LK-01", "a11y", "Đã lưu. Chạm lần nữa để bỏ lưu.", "Gợi ý trợ năng của nút Đã lưu", st="mới", req="YC-4.6")
e("lookupHideTranslation", "LK-01", "button", "Ẩn bản dịch", "Thay nút Dịch câu sau khi đã dịch", max=14, req="YC-3.1")
e("lookupTranslating", "LK-01", "label", "Đang dịch câu…", "Trong khung bản dịch", max=24, req="YC-3.1", src="proto")
e("lookupModelLoading", "LK-01", "label", "Đang tải bộ dịch câu…", "Trong khung bản dịch khi bộ dịch đang tải nền; kèm vạch tiến trình", max=34, req="YC-3.3", st="sửa",
  note="Prototype ghi \"mô hình dịch\"; giao diện dùng \"bộ dịch câu\" như LK-03 và Cài đặt.")
e("lookupMlKitCredit", "LK-01", "label", "Dịch trên máy bằng ML Kit", "Dòng nhỏ dưới bản dịch; dùng cả ở mặt sau thẻ", max=30, req="YC-3.7", legal=True)
e("lookupJustSaved", "LK-01", "label", "Sẽ gặp lại từ ngày mai", "Dòng có dấu tích ngay sau khi lưu", max=30, req="YC-4.11")
e("lookupSavedAgo", "LK-01", "label", "Đã lưu {ago}", "Từ đã lưu từ trước, mở lại bảng tra", max=30, v={"ago": S("6 ngày trước")}, req="YC-8.7", st="sửa",
  note="High-fidelity ghi \"Đã lưu 6 ngày trước · gặp lại sau 2 ngày\": lịch gặp lại không được hiện ở bảng tra (YC-8.7 chỉ cho ba chỗ). Theo prototype.")
e("lookupSavedAgoSentences", "LK-01", "label", "Đã lưu {ago} · {n} câu gốc", "Như trên khi mục có từ 2 câu gốc", max=36, v={"ago": S("6 ngày trước"), "n": N(2)}, req="YC-8.7", st="sửa", src="proto")
e("lookupOtherSentence", "LK-01", "label", "Đã có trong sổ từ với câu khác. Lưu sẽ thêm câu này.", "Từ đã lưu ở bài khác, chưa lưu câu này", max=60, req="YC-4.4", src="proto")
e("lookupMultiRoot", "LK-01", "body", "“{form}” có {count} từ gốc. Chọn đúng từ trước khi lưu.", "Đầu bảng tra khi một dạng ứng với nhiều từ gốc", max=60,
  v={"form": S("saw"), "count": S("hai")}, req="YC-2.3", note="count viết bằng chữ: hai, ba.")
e("lookupNotInDict", "LK-01", "label", "Chưa có trong từ điển.", "Câu đậm khi từ không có trong gói từ điển", max=30, req="YC-2.5")
e("lookupSenseRanked", "LK-01", "hint", "Nghĩa hợp với câu này được xếp lên đầu. Chạm nghĩa khác nếu chưa đúng.", "Dòng nhỏ trên danh sách nghĩa; chỉ hiện khi xếp nghĩa theo câu có bằng chứng rõ (từ loại, ví dụ trùng)", max=80, req="YC-2.1", st="mới",
  note="CHỜ DUYỆT (16/10/2026). Không khẳng định nghĩa đúng.")
e("lookupMoreSenses", "LK-01", "link", "Thêm {n} nghĩa khác", "Nút chữ mở các nghĩa còn lại (bảng hiện 6 nghĩa đầu)", max=24, v={"n": N(4)}, req="YC-2.1", st="mới",
  note="CHỜ DUYỆT (16/10/2026).")
e("lookupError", "LK-01", "error", "Chưa tra được từ này. Bấm Thử lại.", "Lỗi bất ngờ khi tra (không phải do từ điển, không phải không có từ); kèm nút Thử lại", max=60, req="YC-2.6", st="mới",
  note="CHỜ DUYỆT (16/10/2026). Bỏ \"mở lại bài\" của bản trước: mở lại bài không sửa được lỗi tra.")
e("lookupErrorDictionary", "LK-01", "error", "Không mở được từ điển trên máy. Bấm Thử lại.", "Gói từ điển trên máy không mở/đọc được, lần đầu; kèm nút Thử lại", max=60, req="YC-2.6", st="mới",
  note="CHỜ DUYỆT (16/10/2026). Tra từ không dùng mạng nên không có lỗi mạng.")
e("lookupErrorDictionaryPersistent", "LK-01", "error", "Vẫn chưa mở được từ điển. Hãy đóng hẳn ứng dụng rồi mở lại.", "Từ điển vẫn lỗi sau khi đã Thử lại; vẫn giữ nút Thử lại", max=80, req="YC-2.6", st="mới",
  note="CHỜ DUYỆT (16/10/2026).")
e("lookupNotInDictHint", "LK-01", "body", "Dịch cả câu để hiểu nghĩa trong ngữ cảnh.", "Dòng dưới; nút Dịch câu thành nút chính", max=60, req="YC-2.5", st="thống nhất",
  note="Prototype ghi \"Thử dịch cả câu để hiểu nghĩa.\".")
e("lookupProperNoun", "LK-01", "label", "Có thể là tên riêng.", "Câu đậm khi từ viết hoa giữa câu và không có trong từ điển", max=30, req="YC-2.13", src="proto")
e("lookupPhrase", "LK-01", "label", "Cụm từ: “{phrase}”", "Đầu bảng tra khi tra một cụm", max=40, v={"phrase": S("roll out")}, req="YC-2.4", src="proto")
e("lookupPhraseMissing", "LK-01", "body", "Chưa có cụm này trong từ điển. Dịch đoạn đã chọn để hiểu nghĩa.", "Khi kéo chọn nhiều từ mà không có mục cụm từ", req="YC-2.4", st="mới")
e("lookupTranslateSelection", "LK-01", "button", "Dịch đoạn này", "Nút chính trong trường hợp trên", max=16, req="YC-2.4", st="mới")
e("lookupOpenLink", "LK-01", "link", "Mở liên kết", "Khi từ nằm trong liên kết; biểu tượng ↗ vẽ riêng", max=16, req="YC-1.5a", st="thống nhất",
  note="Prototype gắn ký tự ↗ vào chữ; tách ra thành biểu tượng.")
e("lookupTranslateError", "LK-01", "error", "Chưa dịch được câu này. Tra từ và Lưu vẫn dùng bình thường.", "Trong khung bản dịch, kèm nút Thử lại", req="YC-3.5")
e("lookupTranslateOffline", "LK-01", "error", "Chưa có bộ dịch câu và đang mất mạng. Có mạng thì bấm Dịch câu lần nữa. Tra từ và Lưu vẫn dùng được.", "Khi chưa có bộ dịch và mất mạng", req="YC-3.4", st="sửa",
  note="Prototype chưa nói cách khắc phục như YC-3.4 yêu cầu; đổi \"mô hình dịch\" thành \"bộ dịch câu\".")

# ---------------------------------------------------------------- LK-02
e("lk2ChooseWord", "LK-02", "label", "Chọn từ cần tra", "Nhãn trên hàng viên chữ khi đoạn chọn có nhiều từ; dùng lại ở bảng tra mở bằng trình đọc màn hình", max=24, req="YC-1.12, P1-4")
e("lk2SentenceNote", "LK-02", "hint", "Đoạn bạn chọn sẽ được lưu làm câu gốc.", "Dòng nhỏ trên hai nút", max=50, req="YC-1.12")
e("lk2Source", "LK-02", "label", "Tra từ ứng dụng khác", "Tên nguồn của câu gốc lưu từ menu chọn chữ; dùng ở Gặp lại và Chi tiết mục từ", max=28, req="YC-4.8")

# ---------------------------------------------------------------- LK-03
e("dlTitle", "LK-03", "title", "Tải bộ dịch câu?", "Tiêu đề hộp thoại", req="YC-3.3", st="thống nhất", note="Prototype ghi \"Tải mô hình dịch?\".")
e("dlBody", "LK-03", "body", "Dịch câu chạy ngay trên máy, không gửi câu đi đâu. Cần tải một lần.", "Câu giải thích", req="YC-3.3, YC-3.6", st="thống nhất", note="Prototype gộp cả dung lượng vào câu; high-fidelity tách thành hai dòng thông tin.")
e("dlSizeLabel", "LK-03", "label", "Dung lượng", "Dòng thông tin 1, bên trái", max=16, req="YC-3.3")
e("dlSizeValue", "LK-03", "label", "khoảng {mb} MB", "Dòng thông tin 1, bên phải", max=16, v={"mb": N(30)}, req="YC-3.3")
e("dlNetworkLabel", "LK-03", "label", "Mạng hiện tại", "Dòng thông tin 2, bên trái", max=16, req="YC-3.3")
e("dlNetworkMobile", "LK-03", "label", "Dữ liệu di động", "Dòng thông tin 2, bên phải", max=18, req="YC-3.3")
e("dlWifiNote", "LK-03", "hint", "Khi có Wi-Fi, {app} tự tải mà không hỏi.", "Dòng nhỏ dưới thông tin", req="YC-3.3")
e("dlNow", "LK-03", "button", "Tải bằng {network}", "Nút chính", max=14, v={"network": S("4G")}, req="YC-3.3", note="network là 3G, 4G hoặc 5G; không biết loại mạng thì dùng dlNowGeneric.")
e("dlNowGeneric", "LK-03", "button", "Tải ngay", "Nút chính khi không biết loại mạng", max=14, st="mới")

# ---------------------------------------------------------------- RV-01
e("rvExitA11y", "RV-01", "a11y", "Thoát lượt Gặp lại", "Nút ✕; thoát ngay, giữ kết quả", req="YC-5.15", st="sửa", note="Prototype ghi \"Thoát phiên ôn\" (trái #67).")
e("rvMoreA11y", "RV-01", "a11y", "Tùy chọn lượt Gặp lại", "Nút ⋯", req="YC-5.5")
e("rvMenuCardType", "RV-01", "label", "Kiểu thẻ", "Tiêu đề menu ⋯", max=16, req="YC-5.5", st="mới", note="Prototype chỉ mô phỏng menu bằng một thông báo.")
e("rvMenuBySentence", "RV-01", "label", "Theo câu", "Lựa chọn 1, mặc định", max=16, req="YC-5.3, YC-5.5", st="mới")
e("rvMenuByWord", "RV-01", "label", "Theo từ", "Lựa chọn 2", max=16, req="YC-5.4, YC-5.5", st="mới")
e("rvRemaining", "RV-01", "label", "Còn {n} từ", "Bộ đếm ở thanh trên, tính cả từ quay lại do Chưa nhớ", max=12, v={"n": N(4)}, req="YC-5.14")
e("rvFrontSource", "RV-01", "label", "{title} · {ago}", "Mặt trước: tên bài và lúc lưu", max=60, v={"title": S("Remote work, five years on"), "ago": S("6 ngày trước")}, req="YC-5.3")
e("rvAgainPrefix", "RV-01", "label", "Gặp lại trong lượt", "Đứng trước tên bài trên mặt trước, khi thẻ quay lại do Chưa nhớ", max=20, req="YC-5.7", src="proto")
e("rvBackSource", "RV-01", "link", "{source} · {title}", "Mặt sau: nguồn và tên bài, chạm để mở bài", max=60, v={"source": S("worknotes.example"), "title": S("Remote work, five years on")}, req="YC-5.3", src="proto",
  note="High-fidelity chưa vẽ dòng này ở mặt sau; YC-5.3 yêu cầu link về bài gốc.")
e("rvDictExample", "RV-01", "label", "Ví dụ từ từ điển", "Nhãn nhỏ trên mặt trước khi mục không có câu gốc (lưu một từ từ ứng dụng khác)", max=24, req="YC-4.8", st="mới")
e("rvFrontHint", "RV-01", "hint", "Nghĩ thử nghĩa trước khi lật. Đoán sai cũng giúp nhớ lâu hơn.", "Mặt trước, dòng nhắc", max=70, req="YC-5.3, #68")
e("rvFlip", "RV-01", "button", "Lật thẻ", "Nút đầy ngang khi chưa lật", max=14, req="YC-5.3")
e("rvForgot", "RV-01", "button", "Chưa nhớ", "Nút trái sau khi lật; cùng độ nặng với Nhớ", max=12, req="YC-5.7, #80")
e("rvForgotHint", "RV-01", "label", "Quay lại cuối lượt", "Dòng nhỏ dưới nút Chưa nhớ", max=22, req="YC-5.7")
e("rvRemembered", "RV-01", "button", "Nhớ", "Nút phải sau khi lật", max=12, req="YC-5.7, #80")
e("rvRememberedHint", "RV-01", "label", "Gặp lại sau {days} ngày", "Dòng nhỏ dưới nút Nhớ", max=22, v={"days": N(3)}, req="YC-5.7")
e("rvSnackRemembered", "RV-01", "snack", "Đã chấm: Nhớ · gặp lại sau {days} ngày", "Thanh Hoàn tác sau khi chấm Nhớ", v={"days": N(3)}, req="YC-5.13")
e("rvSnackForgot", "RV-01", "snack", "Đã chấm: Chưa nhớ · từ này quay lại cuối lượt", "Thanh Hoàn tác sau khi chấm Chưa nhớ", req="YC-5.13", src="proto")
e("rvExitToast", "RV-01", "toast", "Đã lưu kết quả {n} từ đã chấm.", "Ở Hôm nay sau khi thoát giữa lượt", v={"n": N(3)}, req="YC-5.15", src="proto")

# ---------------------------------------------------------------- RV-02
e("rvDoneTitle", "RV-02", "title", "Bạn nhớ {remembered} trên {total} từ", "Tiêu đề màn kết thúc", max=28, v={"remembered": N(4), "total": N(5)}, req="YC-5.12, #69")
e("rvDoneStreak", "RV-02", "body", "**{word}** đã nhớ {n} lần liền. Từ này đang thành của bạn.", "Câu dẫn khi có mục nhớ liên tiếp từ 2 lần", max=80, v={"word": S("negotiate"), "n": N(3)}, req="YC-5.12")
e("rvDoneAllRemembered", "RV-02", "body", "Mỗi lần nhớ lại, từ ở lại với bạn lâu hơn.", "Câu dẫn khi không có mục nào nổi bật nhưng có mục Nhớ", max=60, req="YC-5.12", src="proto")
e("rvDoneNoneRemembered", "RV-02", "body", "Đoán sai cũng giúp nhớ. Những từ này sẽ gặp lại bạn ngày mai.", "Câu dẫn khi mọi mục là Chưa nhớ", max=70, req="YC-5.12", src="proto")
e("rvDoneForgotChip", "RV-02", "label", "{word} · gặp lại ngày mai", "Viên chữ của mục Chưa nhớ", max=30, v={"word": S("hesitate")}, req="YC-5.12")
e("rvDoneReadHeader", "RV-02", "label", "Đọc tiếp để gặp chúng trong bài", "Tiêu đề nhỏ trên hàng bài", max=36)
e("rvDoneHome", "RV-02", "button", "Về Hôm nay", "Nút phụ", max=22, req="YC-5.12")
e("rvDoneMore", "RV-02", "button", "Gặp lại thêm một lượt", "Nút chữ khi vẫn còn thẻ đến hạn", max=24, req="YC-5.12", src="proto")

# ---------------------------------------------------------------- VB-01
e("vocabTitle", "VB-01", "title", "Sổ từ", "Tiêu đề màn", max=16, req="YC-8.3")
e("vocabCount", "VB-01", "label", "{n} mục đã lưu", "Dưới tiêu đề; ẩn khi sổ từ trống", max=22, v={"n": N(24)}, req="YC-8.3")
e("vocabSortNewest", "VB-01", "label", "Mới nhất", "Cách sắp xếp mặc định; chữ của nút sắp xếp", max=12, req="YC-8.3")
e("vocabSortAz", "VB-01", "label", "A–Z", "Cách sắp xếp thứ hai", max=12, req="YC-8.3")
e("vocabSortA11y", "VB-01", "a11y", "Sắp xếp: {sort}", "Nút sắp xếp dạng menu (high-fidelity)", v={"sort": S("Mới nhất")}, st="mới")
e("vocabSortGroupA11y", "VB-01", "a11y", "Sắp xếp", "Nhóm hai nút sắp xếp (prototype)", src="proto")
e("vocabSearch", "VB-01", "hint", "Tìm trong sổ từ", "Chữ mờ trong ô tìm; cũng là nhãn trợ năng", max=24, req="YC-8.3", st="thống nhất", note="Prototype ghi \"Tìm từ\".")
e("groupToday", "VB-01", "label", "Hôm nay", "Tiêu đề nhóm (Sổ từ và Lịch sử)", max=14, req="YC-8.3, YC-10.5")
e("groupYesterday", "VB-01", "label", "Hôm qua", "Tiêu đề nhóm, chỉ ở Lịch sử", max=14, req="YC-10.5")
e("groupThisWeek", "VB-01", "label", "Tuần này", "Tiêu đề nhóm", max=14, req="YC-8.3, YC-10.5", st="thống nhất",
  note="High-fidelity HS-01 ghi \"Tuần trước\"; dùng \"Tuần này\" như prototype và YC-8.3 để các nhóm không chồng nhau.")
e("groupEarlier", "VB-01", "label", "Trước đó", "Tiêu đề nhóm cuối", max=14, req="YC-8.3")
e("vocabRowMeta", "VB-01", "label", "{gloss} · {n} câu", "Dòng phụ của mỗi mục", max=44, v={"gloss": S("thương lượng, đàm phán"), "n": N(2)}, req="YC-8.3")
e("vocabPhraseTag", "VB-01", "label", "cụm", "Nhãn nhỏ cạnh mục là cụm từ", max=6, req="YC-4.9")
e("vocabNoResult", "VB-01", "title", "Không thấy “{q}”", "Khi tìm không ra", max=34, v={"q": S("negotiatd")}, src="proto")
e("vocabNoResultHint", "VB-01", "body", "Thử từ gốc, ví dụ “negotiate” thay cho “negotiated”.", "Dưới dòng trên", max=70, src="proto")
e("vocabEmptyCard", "VB-01", "body", "Gặp một từ đáng nhớ? Chạm vào nó, rồi bấm **Lưu**.", "Sổ từ trống: câu minh họa chữ có chân, \"Lưu\" mang dấu tô", max=60, req="YC-8.3")
e("vocabEmptyTitle", "VB-01", "title", "Chưa có mục nào", "Sổ từ trống: tiêu đề", req="YC-8.3", st="thống nhất", note="Prototype ghi \"Chưa có từ nào\"; dùng \"mục\" như bộ đếm \"24 mục đã lưu\".")
e("vocabEmptyBody", "VB-01", "body", "Từ sẽ nằm ở đây cùng câu bạn đã đọc. Ngày mai bạn sẽ gặp lại nó.", "Sổ từ trống: câu dưới tiêu đề", req="YC-8.3", st="thống nhất",
  note="Prototype có câu khác; giữ bản của high-fidelity vì câu minh họa đã nói cách lưu.")

# ---------------------------------------------------------------- VB-02
e("entryDelete", "VB-02", "link", "Xóa mục", "Nút chữ màu xóa góc trên phải; có Hoàn tác", max=10, req="YC-4.6, YC-8.5")
e("entryIpaPos", "VB-02", "format", "{ipa} · {pos}", "Dòng dưới từ: IPA và từ loại viết thường; cũng dùng ở mặt sau thẻ", v={"ipa": S("/nɪˈɡoʊʃieɪt/"), "pos": S("động từ")}, req="YC-2.1")
e("entryDueToday", "VB-02", "label", "Có trong lượt Gặp lại hôm nay", "Viên thông tin khi mục đã đến hạn; không bao giờ ghi \"quá hạn\"", max=32, req="YC-8.4, YC-8.7")
e("entryTomorrow", "VB-02", "label", "Gặp lại ngày mai", "Viên thông tin khi còn 1 ngày", max=32, req="YC-8.4")
e("entryInDays", "VB-02", "label", "Gặp lại sau {days} ngày", "Viên thông tin khi còn từ 2 ngày", max=32, v={"days": N(2)}, req="YC-8.4")
e("entrySentenceCount", "VB-02", "label", "{n} câu gốc", "Viên thông tin", max=14, v={"n": N(2)}, src="hifi")
e("entrySentencesHeader", "VB-02", "label", "Câu gốc", "Tiêu đề nhóm câu", max=20, st="thống nhất", note="Prototype ghi \"Câu gốc (2)\"; số đã có ở viên thông tin.")
e("entryChosenSense", "VB-02", "label", "Nghĩa đã chọn: {sense}", "Dưới mỗi câu gốc", max=60, v={"sense": S("thương lượng, đàm phán")}, req="YC-4.2, YC-8.4")
e("entryOpenArticle", "VB-02", "link", "Mở bài", "Nút chữ dưới mỗi câu gốc có nguồn", max=10, req="YC-8.4")
e("entryEditSentence", "VB-02", "link", "Sửa câu", "Nút chữ, mở VB-03", max=10, req="YC-4.3")
e("entryDeleteSentence", "VB-02", "link", "Xóa câu", "Nút chữ màu xóa; có Hoàn tác", max=10, req="YC-4.6, YC-8.5")
e("entryDeletedSnack", "VB-02", "snack", "Đã xóa “{word}” khỏi sổ từ.", "Thanh Hoàn tác sau khi xóa mục (hoặc xóa câu gốc cuối cùng)", v={"word": S("negotiate")}, req="YC-8.5", st="sửa",
  note="Prototype ghi \"Đã xóa … và lịch ôn của từ này\" (chữ \"ôn\" trái #67).")
e("sentenceDeletedSnack", "VB-02", "snack", "Đã xóa câu gốc.", "Thanh Hoàn tác sau khi xóa một câu", req="YC-8.5", src="proto")

# ---------------------------------------------------------------- VB-03
e("editTitle", "VB-03", "title", "Sửa câu gốc", "Tiêu đề tấm trượt", req="YC-4.3")
e("editHint", "VB-03", "hint", "Kéo hai đầu để chọn đúng câu sẽ hiện trên thẻ Gặp lại.", "Dưới tiêu đề", max=70, req="YC-4.3", st="sửa",
  note="High-fidelity ghi \"câu bạn muốn ôn\" (trái #67).")
e("editTooLong", "VB-03", "hint", "Câu mới dài {n} từ. Câu quá dài sẽ khó nhớ; nên giữ dưới 30 từ.", "Khi câu sau khi sửa dài hơn 30 từ", max=80, v={"n": N(34)}, st="sửa",
  note="High-fidelity ghi \"khó ôn\" (trái #67).")
e("editStartA11y", "VB-03", "a11y", "Kéo để chỉnh đầu câu", "Tay nắm đầu câu", st="mới")
e("editEndA11y", "VB-03", "a11y", "Kéo để chỉnh cuối câu", "Tay nắm cuối câu", st="mới")

# ---------------------------------------------------------------- HS-01
e("historyTitle", "HS-01", "title", "Lịch sử", "Tiêu đề màn", max=16, req="YC-10.5")
e("historyCount", "HS-01", "label", "{n} bài đã mở", "Dưới tiêu đề", max=22, v={"n": N(12)}, req="YC-10.5")
e("historySearchA11y", "HS-01", "a11y", "Tìm theo tiêu đề hoặc nguồn", "Nút kính lúp; cũng là chữ mờ trong ô tìm", req="YC-10.5", st="mới")
e("historyFilterA11y", "HS-01", "a11y", "Lọc theo trạng thái", "Nhóm ba bộ lọc", st="thống nhất", note="Prototype ghi \"Lọc\".")
e("filterAll", "HS-01", "label", "Tất cả", "Bộ lọc mặc định, không kèm số", max=14, req="YC-10.5")
e("filterReading", "HS-01", "label", "Đang đọc", "Bộ lọc", max=14, req="YC-10.5")
e("filterDone", "HS-01", "label", "Đã đọc xong", "Bộ lọc; cũng là nhãn trạng thái trên hàng bài", max=14, req="YC-10.5")
e("historyRowMeta", "HS-01", "label", "{domain} · {n} từ đã lưu", "Dòng phụ của hàng bài; bỏ phần sau khi chưa lưu từ nào", max=44, v={"domain": S("worknotes.example"), "n": N(3)}, req="YC-10.1")
e("historyPercent", "HS-01", "format", "{percent}%", "Tiến độ ở cuối hàng; Lịch sử và Chi tiết bài là hai nơi duy nhất có phần trăm", v={"percent": N(40)}, req="YC-10.2")
e("historyPercentEstimate", "HS-01", "format", "khoảng {percent}%", "Tiến độ của bài đọc ở trang gốc, là ước lượng", v={"percent": N(55)}, req="YC-10.2", st="mới")
e("historyFooter", "HS-01", "hint", "Bài đọc tới cuối sẽ chuyển sang Đã đọc xong.", "Dòng cuối danh sách", max=60, req="YC-10.3", src="hifi")
e("historyEmptyTitle", "HS-01", "title", "Chưa có bài nào", "Lịch sử trống", src="proto")
e("historyEmptyBody", "HS-01", "body", "Bài bạn mở bằng nút Chia sẻ hoặc dán link sẽ nằm ở đây, kèm vị trí đang đọc.", "Lịch sử trống", src="proto")
e("historyEmptyDoneTitle", "HS-01", "title", "Chưa đọc xong bài nào", "Bộ lọc Đã đọc xong không có bài", src="proto")
e("historyEmptyDoneBody", "HS-01", "body", "Bài chuyển sang đây khi bạn đọc tới cuối.", "Như trên", src="proto")
e("historyEmptyReadingTitle", "HS-01", "title", "Không có bài đang đọc", "Bộ lọc Đang đọc không có bài", src="proto")
e("historyEmptyReadingBody", "HS-01", "body", "Mọi bài đều đã đọc xong.", "Như trên", src="proto")
e("historyMoreA11y", "HS-01", "a11y", "Tùy chọn Lịch sử", "Nút ⋯ trên thanh tiêu đề Lịch sử", req="YC-10.8, #84", st="mới")
e("historyClearAll", "HS-01", "link", "Xóa toàn bộ lịch sử", "Mục menu ⋯, chữ màu xóa", max=24, req="YC-10.8, #84", st="mới")
e("historyClearAllHint", "HS-01", "hint", "Từ đã lưu vẫn giữ", "Dòng phụ của mục trên", max=24, req="YC-10.8", st="mới")
e("historyClearedSnack", "HS-01", "snack", "Đã xóa {n} bài khỏi lịch sử. Từ đã lưu vẫn giữ.", "Thanh Hoàn tác sau khi xóa toàn bộ lịch sử", v={"n": N(12)}, req="YC-10.8, YC-8.5, #84", st="mới")
e("historyRemovedSnack", "HS-01", "snack", "Đã xóa bài khỏi lịch sử. Từ đã lưu vẫn giữ.", "Thanh Hoàn tác sau khi xóa một bài", req="YC-10.8, YC-8.5", src="proto")

# ---------------------------------------------------------------- HS-02
e("articleOpenedLine", "HS-02", "label", "Đọc gần nhất {when} · mở lần đầu {date}", "Dưới tiêu đề bài", max=50, v={"when": S("hôm nay"), "date": S("10/10")}, req="YC-10.1")
e("articleSavedHeader", "HS-02", "label", "Đã lưu từ bài này · {n}", "Tiêu đề nhóm viên từ", max=30, v={"n": N(3)}, req="YC-10.7", st="thống nhất", note="Prototype ghi \"Đã lưu từ bài này (3)\".")
e("articleSavedNone", "HS-02", "body", "Chưa lưu từ nào từ bài này.", "Khi bài chưa có mục đã lưu", max=40, req="YC-10.7", src="proto")
e("articleMarkDone", "HS-02", "button", "Đánh dấu đã xong", "Nút nửa màn, bài đang đọc", max=16, req="YC-10.3", note="Bản ngắn của finMarkDone vì nút chỉ rộng nửa màn.")
e("articleMarkReading", "HS-02", "button", "Chuyển về Đang đọc", "Nút nửa màn, bài đã đọc xong", max=18, req="YC-10.3", src="proto")
e("articleReopen", "HS-02", "button", "Mở lại", "Nút chính khi bài đã đọc xong", max=14, req="YC-10.6", src="proto")
e("articleRemove", "HS-02", "link", "Xóa khỏi lịch sử", "Nút chữ màu xóa; có Hoàn tác", max=20, req="YC-10.8")
e("articleRemoveNote", "HS-02", "label", "từ đã lưu vẫn giữ", "Phần phụ cùng dòng với nút trên", max=20, req="YC-10.8")
e("articleReopenOffline", "HS-02", "error", "Không có mạng. Bài chưa lưu trên máy nên chưa mở được.", "Mở bài có nội dung lưu tạm đã bị xóa khi mất mạng", req="YC-10.6", src="proto")

# ---------------------------------------------------------------- ST-01
e("settingsTitle", "ST-01", "title", "Cài đặt", "Tiêu đề màn", max=16)
e("settingsGroupRead", "ST-01", "label", "Đọc", "Tiêu đề nhóm", max=16)
e("settingsGroupUi", "ST-01", "label", "Giao diện", "Tiêu đề nhóm", max=16)
e("settingsGroupData", "ST-01", "label", "Dữ liệu", "Tiêu đề nhóm", max=16)
e("settingsGroupInfo", "ST-01", "label", "Thông tin", "Tiêu đề nhóm", max=16)
e("settingsDisplay", "ST-01", "label", "Hiển thị bài đọc", "Hàng, mở RD-03", max=28)
e("settingsDisplayValue", "ST-01", "format", "{font} · {size}", "Giá trị bên phải hàng trên, nền Theo máy", v={"font": S("Literata"), "size": N(18)})
e("settingsDisplayValueBg", "ST-01", "format", "{font} · {size} · nền {bg}", "Như trên khi chọn nền khác Theo máy; bg là tên nền viết thường", v={"font": S("Literata"), "size": N(18), "bg": S("kem")}, src="proto",
  alt=["Literata · 18 · nền trắng", "Literata · 18 · nền tối"])
e("settingsModel", "ST-01", "label", "Bộ dịch câu", "Hàng", max=28, req="YC-3.3", st="thống nhất", note="Prototype ghi \"Mô hình dịch Anh–Việt\".")
e("settingsModelReady", "ST-01", "label", "Đã tải · {mb} MB", "Giá trị khi đã có bộ dịch", max=22, v={"mb": N(31)})
e("settingsModelMissing", "ST-01", "label", "Chưa tải · tự tải khi có Wi-Fi", "Giá trị khi chưa có", max=32, req="YC-3.3", src="proto")
e("settingsModelLoading", "ST-01", "label", "Đang tải · {percent}%", "Giá trị khi đang tải nền", max=22, v={"percent": N(40)}, req="YC-3.3", st="mới")
e("settingsQuickOpen", "ST-01", "label", "Mở bài nhanh", "Hàng, mở ST-05", max=28, req="YC-8.6")
e("settingsQuickOpenFab", "ST-01", "label", "Nút nổi", "Giá trị", max=14, req="YC-8.6", st="thống nhất", note="Prototype ghi \"Nút nổi + trên mọi tab\".")
e("settingsQuickOpenField", "ST-01", "label", "Ô dán link", "Giá trị", max=14, req="YC-8.6", st="thống nhất", note="Prototype ghi \"Ô dán link trên Hôm nay\".")
e("settingsPrivacy", "ST-01", "label", "Quyền riêng tư", "Hàng, mở ST-02", max=28, legal=True, st="thống nhất", note="Prototype ghi \"Quyền riêng tư và dữ liệu\".")
e("settingsPrivacyOn", "ST-01", "label", "Đang gửi sự kiện", "Giá trị", max=22, legal=True)
e("settingsPrivacyOff", "ST-01", "label", "Không gửi sự kiện", "Giá trị", max=22, legal=True, src="proto")
e("settingsExport", "ST-01", "label", "Xuất sổ từ (CSV)", "Hàng; mở bảng chia sẻ của hệ thống", max=28, req="YC-6.10")
e("settingsExportValue", "ST-01", "label", "{n} mục", "Giá trị", max=12, v={"n": N(24)}, st="thống nhất", note="Prototype ghi \"24 mục · dùng khi đổi máy\".")
e("settingsExportEmpty", "ST-01", "toast", "Sổ từ chưa có mục nào để xuất.", "Bấm Xuất khi sổ từ trống", st="mới", req="YC-6.10")
e("settingsExportError", "ST-01", "toast", "Chưa xuất được sổ từ. Thử lại sau.", "Tạo tệp thất bại", st="mới", req="YC-6.10")
e("settingsAbout", "ST-01", "label", "Giới thiệu và nguồn dữ liệu", "Hàng, mở ST-03", max=30, req="YC-2.11")
e("settingsPolicy", "ST-01", "label", "Chính sách quyền riêng tư", "Hàng, mở ST-04", max=30, req="YC-6.6", legal=True)
e("settingsWipe", "ST-01", "link", "Xóa toàn bộ dữ liệu", "Hàng màu xóa ở nhóm riêng, mở DL-01", max=24, req="YC-6.5")
e("settingsVersion", "ST-01", "label", "{app} {version} · bản thử nghiệm", "Dòng cuối màn", max=34, v={"version": S(VERSION)})

# ---------------------------------------------------------------- ST-05
e("quickOpenTitle", "ST-01", "title", "Mở bài nhanh", "Tiêu đề tấm trượt", req="YC-8.6", src="proto")
e("quickOpenIntro", "ST-01", "body", "Chọn cách mở bài bằng link khi không dùng nút Chia sẻ.", "Câu dẫn", req="YC-8.6", src="proto")
e("quickOpenFab", "ST-01", "label", "Nút nổi +", "Lựa chọn 1", max=24, req="YC-8.6", src="proto")
e("quickOpenFabDesc", "ST-01", "hint", "Mặc định. Hôm nay gọn hơn; mở bài được từ Sổ từ và Lịch sử.", "Mô tả lựa chọn 1", req="YC-8.6", src="proto")
e("quickOpenField", "ST-01", "label", "Ô dán link trên Hôm nay", "Lựa chọn 2", max=26, req="YC-8.6", src="proto")
e("quickOpenFieldDesc", "ST-01", "hint", "Không có nút nổi. Ô dán link luôn nằm trên màn Hôm nay.", "Mô tả lựa chọn 2", req="YC-8.6", src="proto")

# ---------------------------------------------------------------- ST-02 (pháp lý)
e("privacyTitle", "ST-02", "title", "Quyền riêng tư", "Tiêu đề màn", legal=True, st="thống nhất", note="Prototype ghi \"Quyền riêng tư và dữ liệu\".")
e("privacyToggle", "ST-02", "label", "Gửi sự kiện sử dụng", "Hàng công tắc", max=28, req="YC-6.4", legal=True)
e("privacyToggleBody", "ST-02", "body", "Giúp cải thiện ứng dụng. Không kèm nội dung bài, câu, từ hay link.", "Dòng phụ của công tắc", req="YC-6.4, YC-9.2", legal=True, st="thống nhất",
  note="Prototype ghi \"Ví dụ “đã lưu một từ”. …\"; giữ bản của high-fidelity vì nói mục đích.")
e("privacyConsentOn", "ST-02", "label", "Bạn đồng ý ngày {date} · chính sách bản {policy}", "Dưới công tắc khi đang đồng ý", max=56, v={"date": S("14/10/2026"), "policy": S("1.0")}, req="YC-6.3", legal=True, src="hifi")
e("privacyConsentOff", "ST-02", "label", "Bạn chưa đồng ý · chính sách bản {policy}", "Như trên khi đã từ chối từ đầu", max=56, v={"policy": S("1.0")}, req="YC-6.3", legal=True, st="mới")
e("privacyConsentWithdrawn", "ST-02", "label", "Bạn rút đồng ý ngày {date}", "Như trên khi đã rút lại", max=56, v={"date": S("20/10/2026")}, req="YC-6.3, YC-6.4", legal=True, st="mới")
e("privacyWhereHeader", "ST-02", "label", "Dữ liệu của bạn ở đâu", "Tiêu đề nhóm", max=28, legal=True, st="thống nhất", note="Prototype ghi \"Dữ liệu của bạn nằm ở đâu\".")
e("privacyOnDevice", "ST-02", "label", "Trên máy này", "Hàng 1, câu đậm", max=24, legal=True)
e("privacyOnDeviceBody", "ST-02", "body", "Sổ từ, lịch Gặp lại, lịch sử đọc, lịch sử tra từ, bài lưu tạm", "Hàng 1, câu thường", req="YC-2.12, YC-6.5, mục 5.3", legal=True, st="sửa",
  note="Thêm \"lịch sử tra từ\" vì ứng dụng có ghi (YC-2.12) mà hai bản thiết kế đều thiếu; \"lịch ôn\" đổi theo #67.")
e("privacySent", "ST-02", "label", "Gửi đi khi bạn đồng ý", "Hàng 2, câu đậm", max=28, legal=True)
e("privacySentBody", "ST-02", "body", "Sự kiện sử dụng, ví dụ “đã xong một lượt Gặp lại”", "Hàng 2, câu thường", req="YC-9.2", legal=True)
e("privacyNever", "ST-02", "label", "Không bao giờ gửi", "Hàng 3, câu đậm", max=24, legal=True)
e("privacyNeverBody", "ST-02", "body", "Nội dung bài, câu, từ đã lưu, link", "Hàng 3, câu thường", req="YC-6.7", legal=True)
e("privacyLossTitle", "ST-02", "label", "Đổi máy hoặc cài lại sẽ mất dữ liệu.", "Khối cảnh báo, câu đậm", max=40, req="YC-6.9", legal=True)
e("privacyLossBody", "ST-02", "body", "Bản này chưa có đồng bộ. Xuất sổ từ để giữ một bản.", "Khối cảnh báo, câu thường; nút Xuất sổ từ ngay dưới", req="YC-6.9", legal=True, st="thống nhất",
  note="Prototype ghi \"Hãy xuất sổ từ\".")
e("privacyOnToast", "ST-02", "toast", "Đã bật gửi sự kiện sử dụng.", "Sau khi bật công tắc", req="YC-6.4", legal=True, src="proto")
e("privacyOffToast", "ST-02", "toast", "Đã dừng gửi. Sự kiện chưa gửi đã được xóa.", "Sau khi tắt công tắc", req="YC-6.4", legal=True, st="thống nhất",
  note="Prototype ghi \"Đã dừng gửi; sự kiện chưa gửi đã bị xóa\".")

# ---------------------------------------------------------------- ST-03 (ghi nguồn)
e("aboutTitle", "ST-03", "title", "Giới thiệu", "Tiêu đề màn", st="thống nhất", note="Prototype ghi \"Giới thiệu và nguồn dữ liệu\" ở thanh trên.")
e("aboutVersion", "ST-03", "label", "Phiên bản {version} · bản thử nghiệm", "Dưới tên ứng dụng", max=34, v={"version": S(VERSION)})
e("aboutTagline", "ST-03", "body", "Đọc bài bạn thích, nhớ từ bạn gặp. Mọi dữ liệu học tập nằm trên máy của bạn.", "Câu giới thiệu", src="hifi")
e("aboutSourcesHeader", "ST-03", "label", "Nguồn dữ liệu và giấy phép", "Tiêu đề nhóm", max=30, req="YC-2.11", legal=True)
e("aboutDict", "ST-03", "label", "Từ điển Anh–Việt", "Hàng 1", max=24, req="YC-2.11", legal=True)
e("aboutDictValue", "ST-03", "label", "{sources}", "Hàng 1, giá trị; điền khi chốt nguồn (D1)", v={"sources": S("Wiktionary và các nguồn mở")}, req="YC-2.11, D1", legal=True, alt=["Wiktionary và các nguồn mở · CC BY-SA 4.0"],
  note="Chờ D1. High-fidelity ghi tạm \"Wiktionary và các nguồn mở\" kèm nhãn CC BY-SA 4.0.")
e("aboutAudio", "ST-03", "label", "Phát âm", "Hàng 2", max=24, legal=True)
e("aboutAudioValue", "ST-03", "label", "Giọng tổng hợp Anh–Mỹ", "Hàng 2, giá trị", max=32, req="mục 5.2", legal=True)
e("aboutTranslate", "ST-03", "label", "Dịch câu", "Hàng 3", max=24, legal=True)
e("aboutTranslateValue", "ST-03", "label", "ML Kit của Google, chạy trên máy", "Hàng 3, giá trị", max=36, req="YC-3.7", legal=True)
e("aboutCoreList", "ST-03", "label", "Danh sách từ cốt lõi", "Hàng 4", max=24, legal=True)
e("aboutCoreListValue", "ST-03", "label", "New General Service List", "Hàng 4, giá trị; nhãn giấy phép CC BY-SA 4.0", max=36, legal=True)
e("aboutSample", "ST-03", "label", "Bài mẫu", "Hàng 5", max=24, legal=True)
e("aboutSampleValue", "ST-03", "label", "VOA Learning English · Phạm vi công cộng", "Hàng 5, giá trị", max=44, req="YC-1.13", legal=True, st="thống nhất",
  note="Prototype ghi \"nội dung minh họa\".")
e("aboutFonts", "ST-03", "label", "Phông chữ", "Hàng 6", max=24, legal=True)
e("aboutFontsValue", "ST-03", "label", "Be Vietnam Pro, Literata, Noto Sans, JetBrains Mono", "Hàng 6, giá trị; nhãn giấy phép OFL", max=56, req="#59", legal=True, st="sửa",
  note="High-fidelity thiếu JetBrains Mono (phông khối mã, #59).")

# ---------------------------------------------------------------- ST-04 (pháp lý, bản nháp)
e("policyTitle", "ST-04", "title", "Chính sách quyền riêng tư", "Tiêu đề màn", max=30, req="YC-6.6", legal=True)
e("policyDraftNote", "ST-04", "label", "Bản {policy} · bản nháp chờ luật sư xem", "Chỉ ở thiết kế và bản thử nội bộ; thay bằng policyVersion trước khi phát hành cho nhóm thử", max=44, v={"policy": S("1.0")}, legal=True, src="hifi")
e("policyVersion", "ST-04", "label", "Bản {policy} · có hiệu lực từ {date}", "Dưới tiêu đề", max=44, v={"policy": S("1.0"), "date": S("…")}, req="YC-6.3", legal=True, st="mới",
  note="Dòng của bản phát hành. Ngày có hiệu lực điền khi luật sư duyệt (D3).")
e("policySummaryHeader", "ST-04", "label", "Tóm tắt", "Tiêu đề khối tóm tắt", legal=True)
e("policySummary1", "ST-04", "legal", "Sổ từ, lịch Gặp lại và bài đã đọc chỉ nằm trên máy của bạn.", "Tóm tắt, ý 1", legal=True, st="sửa", note="\"lịch ôn\" đổi theo #67.")
e("policySummary2", "ST-04", "legal", "Chúng tôi chỉ nhận sự kiện sử dụng khi bạn đồng ý, không kèm nội dung.", "Tóm tắt, ý 2", legal=True)
e("policySummary3", "ST-04", "legal", "Bạn rút đồng ý hoặc xóa toàn bộ dữ liệu được bất cứ lúc nào.", "Tóm tắt, ý 3", legal=True)
e("policyS1Title", "ST-04", "label", "1. Dữ liệu được thu thập", "Tiêu đề mục", legal=True)
e("policyS1Body", "ST-04", "legal", "Khi bạn đồng ý, ứng dụng gửi các sự kiện như mở bài, lưu một mục, xong một lượt Gặp lại, kèm mã cài đặt ngẫu nhiên, nền tảng và phiên bản ứng dụng.", "Nội dung mục 1", req="YC-9.2", legal=True)
e("policyS2Title", "ST-04", "label", "2. Dữ liệu không bao giờ rời máy", "Tiêu đề mục", max=40, legal=True)
e("policyS2Body", "ST-04", "legal", "Nội dung bài, câu, từ bạn lưu và link không được gửi đi dưới bất kỳ hình thức nào, kể cả trong báo cáo lỗi.", "Nội dung mục 2", req="YC-6.7", legal=True)
e("policyS3Title", "ST-04", "label", "3. Quyền của bạn", "Tiêu đề mục", legal=True)
e("policyS3Body", "ST-04", "legal", "Bạn có thể rút lại sự đồng ý trong Cài đặt; ứng dụng dừng gửi ngay và xóa các sự kiện chưa gửi.", "Nội dung mục 3", req="YC-6.4", legal=True)

# ---------------------------------------------------------------- DL-01
e("wipeTitle", "DL-01", "title", "Xóa toàn bộ dữ liệu?", "Tiêu đề bước 1", max=28, req="YC-6.5")
e("wipeIntro", "DL-01", "body", "Những thứ sau sẽ bị xóa khỏi máy này:", "Câu dẫn danh sách", req="YC-6.5")
e("wipeItemVocab", "DL-01", "label", "{n} mục trong sổ từ và lịch Gặp lại", "Danh sách, ý 1", max=44, v={"n": N(24)}, req="YC-6.5", st="sửa", note="\"lịch ôn\" đổi theo #67.")
e("wipeItemHistory", "DL-01", "label", "{n} bài trong lịch sử, bài lưu tạm", "Danh sách, ý 2", max=44, v={"n": N(12)}, req="YC-6.5")
e("wipeItemLookups", "DL-01", "label", "Lịch sử tra từ", "Danh sách, ý 3", max=44, req="YC-6.5")
e("wipeKeepsConsent", "DL-01", "body", "Lựa chọn về gửi sự kiện vẫn giữ nguyên.", "Dòng phụ dưới danh sách", req="YC-6.5", st="mới", legal=True)
e("wipeNoUndo", "DL-01", "label", "Không hoàn tác được.", "Câu đậm màu xóa", max=24, req="YC-6.5")
e("wipeExportHint", "DL-01", "body", "Nên xuất sổ từ trước.", "Câu thường sau câu trên", req="YC-6.9")
e("wipeExportFirst", "DL-01", "button", "Xuất sổ từ trước", "Nút viền", max=22, req="YC-6.9")
e("wipeContinue", "DL-01", "button", "Tiếp tục", "Nút đặc màu xóa, sang bước 2", max=22, req="YC-6.5")
e("wipeStep", "DL-01", "label", "Bước {step} trên 2", "Dòng nhỏ cuối hộp thoại", max=14, v={"step": N(1)}, req="YC-6.5")
e("wipeConfirmTitle", "DL-01", "title", "Xác nhận lần cuối", "Tiêu đề bước 2", req="YC-6.5", src="proto")
e("wipeConfirmBody", "DL-01", "body", "Bạn chắc chắn muốn xóa toàn bộ dữ liệu học tập trên máy này?", "Câu hỏi bước 2", req="YC-6.5", src="proto")
e("wipeConfirm", "DL-01", "button", "Xóa toàn bộ", "Nút đặc màu xóa bước 2", max=22, req="YC-6.5", src="proto")
e("wipeDoneToast", "DL-01", "toast", "Đã xóa toàn bộ dữ liệu. Bài mẫu đã quay lại.", "Ở Hôm nay sau khi xóa", req="YC-6.5", src="proto")

# ---------------------------------------------------------------- SX-01
e("shareExtCancel", "SX-01", "system", "Hủy", "Góc trên trái của tiện ích chia sẻ", max=8)
e("shareExtDone", "SX-01", "system", "Xong", "Góc trên phải và nút chính", max=8)
e("shareExtAdded", "SX-01", "system", "Đã thêm vào Đang đọc", "Câu đậm sau khi thêm bài", max=30, req="YC-1.1")
e("shareExtBody", "SX-01", "system", "Mở {app} để đọc. Bài sẽ chờ ở thẻ Đọc tiếp.", "Câu thường", max=60, req="YC-1.1, YC-8.9")
e("shareExtAlready", "SX-01", "system", "Bài này đã có trong Lịch sử. Mở {app} để đọc tiếp đúng chỗ.", "Khi link đã có trong lịch sử", max=70, req="YC-10.4", st="mới")
e("shareExtNoLink", "SX-01", "system", "Không tìm thấy link trong nội dung được chia sẻ.", "Khi nội dung chia sẻ không có link", max=60, req="YC-1.2", st="mới")

# ---------------------------------------------------------------- Ngoài ứng dụng
e("appName", "SYS", "system", "{app}", "Tên dưới biểu tượng, tên trong bảng Chia sẻ (Android và iOS)", max=12, req="#64", note="Tên làm việc. Đổi một chỗ ở copy_source.py khi chốt tên.")
e("processTextLabel", "SYS", "system", "Tra bằng {app}", "Mục trong menu chọn chữ của Android (PROCESS_TEXT)", max=20, req="YC-1.12")

# ---------------------------------------------------------------- Tệp CSV
e("csvFileName", "CSV", "file", "{appLower}-so-tu-{date}.csv", "Tên tệp xuất; không dấu để mọi máy mở được", v={"appLower": S(APP.lower()), "date": S("2026-10-14")}, req="YC-6.10", st="mới")
e("csvColLemma", "CSV", "file", "Từ gốc hoặc cụm từ", "Cột 1", req="YC-6.10", st="mới")
e("csvColForm", "CSV", "file", "Từ trong bài", "Cột 2", req="YC-6.10", st="mới")
e("csvColSense", "CSV", "file", "Nghĩa đã chọn", "Cột 3", req="YC-6.10", st="mới")
e("csvColSentence", "CSV", "file", "Câu gốc", "Cột 4", req="YC-6.10", st="mới")
e("csvColTitle", "CSV", "file", "Tiêu đề bài", "Cột 5; trống khi lưu từ ứng dụng khác", req="YC-6.10", st="mới")
e("csvColLink", "CSV", "file", "Link bài", "Cột 6; trống khi lưu từ ứng dụng khác", req="YC-6.10", st="mới")
e("csvColDate", "CSV", "file", "Ngày lưu", "Cột 7, dạng YYYY-MM-DD", req="YC-6.10", st="mới")

# ---------------------------------------------------------------- Mẫu định dạng
e("fmtDateLong", "FMT", "format", "EEEE, d 'tháng' M", "Ngày ở Hôm nay; mẫu của gói intl, locale vi", v={}, note="Ra \"Thứ Tư, 14 tháng 10\".")
e("fmtDateShort", "FMT", "format", "dd/MM", "Ngày trong năm nay (mở lần đầu)", note="Khác năm thì dùng dd/MM/yyyy.")
e("relToday", "FMT", "format", "hôm nay", "Thời điểm tương đối, cùng ngày")
e("relYesterday", "FMT", "format", "hôm qua", "Thời điểm tương đối, hôm trước")
e("relDaysAgo", "FMT", "format", "{n} ngày trước", "Từ 2 đến 30 ngày", v={"n": N(6)})
e("relMonthsAgo", "FMT", "format", "{n} tháng trước", "Từ 31 ngày; n = số ngày chia 30, làm tròn xuống", v={"n": N(2)}, st="mới",
  note="Prototype ghi số ngày cho mọi khoảng; \"62 ngày trước\" khó đọc.")
e("metaSep", "FMT", "format", " · ", "Dấu ngăn giữa các phần thông tin trên một dòng")
e("formPast", "FMT", "format", "{form}: quá khứ của {lemma}", "Dòng dạng từ ở bảng tra và mặt sau thẻ", v={"form": S("negotiated"), "lemma": S("negotiate")}, req="YC-2.2")
e("formPastParticiple", "FMT", "format", "{form}: quá khứ phân từ của {lemma}", "Như trên", v={"form": S("replaced"), "lemma": S("replace")}, req="YC-2.2")
e("formPlural", "FMT", "format", "{form}: số nhiều của {lemma}", "Như trên", v={"form": S("children"), "lemma": S("child")}, req="YC-2.2")
e("formIng", "FMT", "format", "{form}: dạng -ing của {lemma}", "Như trên", v={"form": S("nesting"), "lemma": S("nest")}, req="YC-2.2")
e("formThirdPerson", "FMT", "format", "{form}: ngôi thứ ba số ít của {lemma}", "Như trên", v={"form": S("throws"), "lemma": S("throw")}, req="YC-2.2")
e("formComparative", "FMT", "format", "{form}: so sánh hơn của {lemma}", "Như trên", v={"form": S("better"), "lemma": S("good")}, req="YC-2.2", st="mới")
e("formSuperlative", "FMT", "format", "{form}: so sánh nhất của {lemma}", "Như trên", v={"form": S("best"), "lemma": S("good")}, req="YC-2.2", st="mới")
for k, t in [("posNoun", "Danh từ"), ("posVerb", "Động từ"), ("posAdj", "Tính từ"), ("posAdv", "Trạng từ"),
             ("posPhrasalVerb", "Cụm động từ"), ("posIdiom", "Thành ngữ"), ("posPrep", "Giới từ"),
             ("posConj", "Liên từ"), ("posPron", "Đại từ"), ("posInterj", "Thán từ"), ("posDet", "Từ hạn định")]:
    e(k, "FMT", "label", t, "Nhãn nhóm nghĩa trong bảng tra (viết hoa bằng CSS); viết thường khi đứng sau IPA", max=16, req="YC-2.1",
      st="giữ" if t in ("Danh từ", "Động từ", "Tính từ", "Cụm động từ") else "mới")
