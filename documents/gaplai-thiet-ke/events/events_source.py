# -*- coding: utf-8 -*-
"""Nguồn duy nhất cho đặc tả sự kiện sử dụng Gaplai (P1-8).
Sinh events.json (cho code và kiểm thử) và trang Bảng sự kiện bằng build_events.py.

Quy tắc chung (YC-9.2): mỗi sự kiện chỉ có tên, thời điểm, mã cài đặt ngẫu nhiên, nền tảng,
phiên bản ứng dụng và các thuộc tính khai báo dưới đây. Thuộc tính chỉ là giá trị liệt kê,
số nguyên nhỏ hoặc đúng/sai; không thuộc tính nào là chữ tự do.
"""

COMMON = [
    ("install_id", "uuid", None, "Mã cài đặt ngẫu nhiên (UUID v4) tạo lần mở đầu; gửi làm distinct_id. Không gắn với tên, số điện thoại, email, mã quảng cáo."),
    ("timestamp", "datetime", None, "Lúc sự kiện xảy ra, giờ UTC dạng ISO 8601. Hàng đợi giữ nguyên thời điểm này khi gửi muộn (YC-9.3)."),
    ("platform", "enum", ["android", "ios"], "Nền tảng"),
    ("app_version", "semver", None, "Phiên bản ứng dụng, ví dụ 0.1.0"),
]

METRICS = [
    ("M1", "Tỷ lệ kích hoạt", "Trong số mã cài đặt có first_open, phần có từ 5 item_saved trở lên trong 7 × 24 giờ sau first_open.", "Cổng 2: ≥ 50%", ["first_open", "item_saved"]),
    ("M2", "Tỷ lệ ôn hôm sau", "Trong số mã cài đặt có item_saved vào ngày D (ngày đầu tiên có lưu), phần có review_started vào ngày D + 1. Ngày tính theo giờ Việt Nam (UTC+7).", "Cổng 2: ≥ 40%", ["item_saved", "review_started"]),
    ("M3", "Giữ chân tuần 4", "Trong số mã cài đặt có first_open, phần có ít nhất một sự kiện (trừ consent_changed) trong ngày 22 đến 28 sau first_open.", "Cổng 2: ≥ 25%", ["first_open", "*"]),
    ("M4", "Phiên ôn mỗi tuần", "Số review_started của mỗi mã cài đặt trong một tuần; người dùng hoạt động là mã có ít nhất một sự kiện trong tuần. Báo cả số review_completed.", "Cổng 2: người dùng hoạt động có ≥ 3 phiên mỗi tuần", ["review_started", "review_completed"]),
    ("M5", "Mở bài thành công ở chế độ đọc", "article_opened có open_index = 1 và display = reader, chia cho mọi article_opened có open_index = 1.", "Theo dõi; thử nghiệm 1 đặt ngưỡng 80%", ["article_opened"]),
    ("M6", "Tra từ không có trong từ điển", "word_looked_up có in_dictionary = false, chia cho mọi word_looked_up.", "Theo dõi", ["word_looked_up"]),
    ("M7", "Bài được mở lại để đọc tiếp", "article_opened có open_index = 2, chia cho article_opened có open_index = 1.", "Theo dõi", ["article_opened"]),
    ("M8", "Bài được đọc xong", "article_finished chia cho article_opened có open_index = 1.", "Theo dõi", ["article_finished", "article_opened"]),
    ("M9", "Lần tra rơi vào từ đang được tô", "word_looked_up có highlighted = true, chia cho word_looked_up có source = in_article.", "Theo dõi", ["word_looked_up"]),
    ("M10", "Phiên ôn theo nơi bắt đầu", "review_started theo source; so với M4 để biết Gặp lại đặt dưới Đọc tiếp có làm giảm số phiên không (#74).", "Theo dõi; đảo thứ tự nếu thấp hơn kỳ vọng", ["review_started"]),
    ("M11", "Đổi nghĩa chọn sẵn", "item_saved có sense = changed, chia cho mọi item_saved. Kiểm chứng giả định ở mục 9.2.", "Giả định: hiếm", ["item_saved"]),
]

EVENTS = []


def ev(name, req, when, screens, props, metrics, not_when=None, status="giữ", note=None, proto=True):
    EVENTS.append(dict(name=name, req=req, when=when, not_when=not_when, screens=screens, props=props,
                       metrics=metrics, status=status, note=note, proto=proto))


def P(name, typ, values, desc, status="giữ"):
    # values: list of (value, nhãn) cho enum; (min, max) cho int; None cho bool
    return dict(name=name, type=typ, values=values, desc=desc, status=status)


ev("first_open", "YC-9, YC-6.1",
   "Lần mở đầu tiên sau khi cài. Ứng dụng ghi lại thời điểm trên máy và chỉ gửi nếu người dùng chọn Đồng ý ở OB-01, ngay sau consent_changed, với thời điểm gốc.",
   [("OB-01", "Mở ứng dụng lần đầu, kể cả mở lần đầu qua Chia sẻ (YC-7.6)")],
   [], ["M1", "M3"],
   not_when="Người dùng chọn Không đồng ý: bản ghi bị bỏ, không gửi.", status="làm rõ",
   note="Sự kiện xảy ra trước khi có đồng ý; quy tắc gửi sau khi đồng ý giữ đúng YC-9.1.")

ev("consent_changed", "YC-9, YC-6.3, YC-6.4",
   "Người dùng chọn Đồng ý ở OB-01, hoặc bật công tắc Gửi sự kiện sử dụng ở ST-02.",
   [("OB-01", "Bấm Đồng ý gửi sự kiện"), ("ST-02", "Bật công tắc")],
   [P("state", "enum", [("granted", "đồng ý")], "Trạng thái mới", status="giữ")],
   [], not_when="Rút lại đồng ý: không gửi gì, dừng ngay và xóa hàng đợi (YC-6.4).", status="giữ",
   note="Quyết định #85: chỉ gửi khi đồng ý; rút đồng ý thì không gửi gì.")

ev("article_opened", "YC-9, YC-1, YC-8.2, YC-8.8, YC-10.6",
   "Nội dung bài đã hiện: chế độ đọc dựng xong, hoặc trang gốc tải xong. Tính mỗi lần mở, kể cả mở lại.",
   [("EN-01 → RD-01", "Mở bài mới bằng Chia sẻ, dán link, gợi ý link vừa sao chép"),
    ("EN-01 → RD-02", "Không tách được nội dung, hiện trang gốc"),
    ("OB-02, LN-01, HM-01, VB-01", "Mở bài mẫu"),
    ("HM-01", "Chạm thẻ Đọc tiếp, nút Đọc tiếp hoặc Bắt đầu đọc"),
    ("RD-01", "Mở lại ứng dụng trong 30 phút và vào thẳng bài (YC-8.8)"),
    ("HS-01, HS-02", "Chạm một bài, nút Đọc tiếp hoặc Mở lại"),
    ("VB-02", "Nút Mở bài dưới câu gốc"),
    ("RV-02", "Nút Đọc tiếp")],
   [P("method", "enum", [("share", "Chia sẻ"), ("paste_link", "dán link hoặc gợi ý link vừa sao chép"), ("sample", "bài mẫu"),
                         ("continue_card", "thẻ Đọc tiếp"), ("auto_resume", "tự mở lại trong 30 phút"), ("history", "Lịch sử"),
                         ("vocab_entry", "Chi tiết mục từ"), ("review_end", "màn kết thúc Gặp lại")],
      "Lần mở đầu (open_index = 1): bài vào ứng dụng bằng cách nào, gồm cả bài thêm từ iPhone rồi mở ở thẻ Đọc tiếp (share). Lần mở sau: người dùng chạm ở đâu.", status="giữ"),
    P("display", "enum", [("reader", "chế độ đọc"), ("original", "trang gốc")], "Cách hiển thị"),
    P("open_index", "enum", [("1", "lần đầu"), ("2", "lần thứ hai"), ("3+", "từ lần thứ ba")],
      "Lần mở thứ mấy của bài này trên máy. Thay \"mở lần đầu hay mở lại\" của YC-9: vẫn suy ra được, và tính được M7.", status="giữ")],
   ["M3", "M5", "M7", "M8"],
   not_when="Mở thất bại (link sai, chưa hỗ trợ PDF, mất mạng, hủy ở EN-01): không có sự kiện.", status="giữ",
   note="Quyết định #86: open_index và hai giá trị method vocab_entry, review_end.")

ev("continue_dismissed", "YC-9, YC-8.9, #74",
   "Chọn \"Không đọc tiếp bài này\" ở menu ⋯ của thẻ Đọc tiếp, và thanh Hoàn tác hết thời gian mà không bị bấm.",
   [("HM-01", "Menu ⋯ → Không đọc tiếp bài này")],
   [P("progress_bucket", "enum", [(str(x), f"{x}–{x + 9}%") for x in range(0, 100, 10)], "Tiến độ bài, làm tròn xuống theo nấc 10%")],
   ["M3"], not_when="Người dùng bấm Hoàn tác.", status="làm rõ",
   note="Gửi sau khi hết thời gian Hoàn tác để không đếm nhầm thao tác đã hủy.")

ev("article_finished", "YC-9, YC-10.3, YC-10.12",
   "Bài chuyển sang Đã đọc xong: đọc tới 90% ở chế độ đọc hoặc tới cuối trang gốc, hoặc người dùng tự đánh dấu.",
   [("RD-01", "Cuộn tới 90%"), ("RD-01 (khối Xong bài)", "Bấm Đánh dấu đã đọc xong"), ("HS-02", "Bấm Đánh dấu đã xong"), ("RD-02", "Cuộn tới cuối trang gốc")],
   [P("display", "enum", [("reader", "chế độ đọc"), ("original", "trang gốc")], "Cách hiển thị"),
    P("how", "enum", [("reached_end", "đọc tới cuối"), ("marked_done", "tự đánh dấu")], "Cách chuyển trạng thái")],
   ["M3", "M8"], not_when="Bài đã ở trạng thái Đã đọc xong.",
   note="Nếu người dùng chuyển bài về Đang đọc rồi đọc xong lần nữa, sự kiện được gửi lần nữa.")

ev("word_looked_up", "YC-9, YC-2, YC-1.12",
   "Bảng tra mở cho một từ hoặc cụm; mỗi lần đổi sang từ khác khi bảng đang mở cũng tính là một lần tra.",
   [("RD-01 → LK-01", "Chạm một từ, kéo chọn một cụm"), ("RD-02", "Chọn chữ → Tra từ"), ("LK-02", "Menu chọn chữ ở ứng dụng khác (Android)")],
   [P("in_dictionary", "bool", None, "Có trong gói từ điển; tên riêng và từ chưa có là false"),
    P("source", "enum", [("in_article", "trong bài, kể cả trang gốc"), ("process_text", "menu chọn chữ")], "Nơi tra"),
    P("highlighted", "bool", None, "Từ đang được tô vì đã lưu; luôn false ở trang gốc và menu chọn chữ"),
    P("kind", "enum", [("word", "từ"), ("phrase", "cụm từ")], "Từ hay cụm")],
   ["M3", "M6", "M9"])

ev("sentence_translated", "YC-9, YC-3",
   "Bản dịch đã hiện, hoặc dịch báo lỗi, sau khi bấm Dịch câu hay Dịch đoạn này.",
   [("LK-01", "Dịch câu, Dịch đoạn này"), ("LK-02", "Dịch câu"), ("RV-01", "Dịch câu ở mặt sau thẻ")],
   [P("result", "enum", [("success", "thành công"), ("error", "lỗi")], "Kết quả"),
    P("error_type", "enum", [("offline_no_model", "chưa có bộ dịch, mất mạng"), ("translate_failed", "dịch lỗi"), ("download_failed", "tải bộ dịch lỗi")],
      "Chỉ có khi result = error", status="làm rõ")],
   ["M3"], not_when="Bấm Để sau ở LK-03 (chưa dịch); bấm Ẩn bản dịch.",
   note="Dùng để theo dõi thử nghiệm 2 (chất lượng ML Kit) sau khi phát hành.")

ev("item_saved", "YC-9, YC-4",
   "Bấm Lưu thành công: tạo mục mới hoặc thêm câu gốc vào mục có sẵn.",
   [("LK-01", "Lưu"), ("LK-02", "Lưu")],
   [P("save_type", "enum", [("new_item", "mục mới"), ("add_sentence", "thêm câu gốc")], "Mục mới hay thêm câu"),
    P("kind", "enum", [("word", "từ"), ("phrase", "cụm từ")], "Từ hay cụm"),
    P("sense", "enum", [("default", "nghĩa chọn sẵn"), ("changed", "đã đổi nghĩa")], "Nghĩa đã chọn là nghĩa mặc định hay đã đổi")],
   ["M1", "M2", "M3", "M11"], not_when="Bấm Đã lưu để bỏ lưu: không có sự kiện.",
   note="Lưu rồi bỏ lưu ngay vẫn tính một lần lưu; M1 có thể cao hơn thực một chút. Chấp nhận ở Bản 0.")

ev("review_started", "YC-9, YC-5, YC-5.9, #74",
   "Màn Gặp lại mở với thẻ đầu tiên của lượt.",
   [("HM-01", "Bắt đầu ở khối Gặp lại"), ("RD-01 (khối Xong bài)", "Gặp lại N từ"), ("RV-02", "Gặp lại thêm một lượt")],
   [P("card_count", "int", (1, 20), "Số thẻ của lượt"),
    P("source", "enum", [("home", "Hôm nay"), ("finish_block", "khối Xong bài"), ("next_round", "kết thúc lượt trước")], "Nơi bắt đầu"),
    P("returning", "bool", None, "Lượt đầu sau khi vắng từ 3 ngày (YC-5.9)")],
   ["M2", "M3", "M4", "M10"])

ev("card_answered", "YC-9, YC-5.7",
   "Chấm Nhớ hoặc Chưa nhớ. Thẻ quay lại do Chưa nhớ được chấm lần nữa thì gửi lần nữa.",
   [("RV-01", "Nhớ, Chưa nhớ")],
   [P("card_type", "enum", [("sentence", "theo câu"), ("word", "theo từ")], "Kiểu thẻ"),
    P("result", "enum", [("remembered", "Nhớ"), ("forgot", "Chưa nhớ")], "Kết quả")],
   ["M3"])

ev("card_undone", "YC-9, YC-5.13",
   "Bấm Hoàn tác trên thanh sau khi chấm.",
   [("RV-01", "Hoàn tác")],
   [P("card_type", "enum", [("sentence", "theo câu"), ("word", "theo từ")], "Kiểu thẻ")],
   ["M3"])

ev("review_completed", "YC-9, YC-5.12",
   "Chấm xong thẻ cuối và màn kết thúc hiện. Một lần mỗi lượt.",
   [("RV-01 → RV-02", "Chấm thẻ cuối")],
   [P("cards_reviewed", "int", (1, 20), "Số từ khác nhau đã chấm trong lượt"),
    P("cards_remembered", "int", (0, 20), "Số từ có lần chấm đầu là Nhớ; khớp tiêu đề \"Bạn nhớ X trên Y từ\"", status="làm rõ")],
   ["M4"], not_when="Thoát giữa lượt (YC-5.15): kết quả đã có trong card_answered.")

ev("audio_played", "YC-9, YC-2.7",
   "Âm thanh bắt đầu phát.",
   [("LK-01, LK-02", "Nút phát âm"), ("RV-01", "Nút phát âm mặt sau"), ("VB-02", "Nút phát âm")],
   [P("audio_source", "enum", [("pack", "gói âm thanh"), ("device_tts", "giọng đọc của máy")], "Nguồn âm thanh")],
   ["M3"], not_when="Bấm để dừng âm thanh đang phát.")

ev("vocab_exported", "YC-9, YC-6.10",
   "Tệp CSV đã tạo xong và bảng chia sẻ của hệ thống đã mở.",
   [("ST-01", "Xuất sổ từ (CSV)"), ("ST-02", "Xuất sổ từ (CSV)"), ("DL-01", "Xuất sổ từ trước")],
   [], ["M3"], not_when="Sổ từ trống; tạo tệp lỗi. Ứng dụng không biết người dùng có gửi tệp đi hay không.")

DECISIONS = [
    ("#85", "consent_changed chỉ gửi khi đồng ý", "Rút đồng ý không gửi gì; dừng ngay và xóa hàng đợi (YC-6.4). Không đo được tỷ lệ rút đồng ý."),
    ("#86", "article_opened có open_index và hai cách mở mới", "open_index 1, 2, 3+ thay \"mở lần đầu hay mở lại\"; thêm vocab_entry, review_end. Lần đầu ghi bài vào bằng cách nào, lần sau ghi chạm ở đâu."),
    ("#87", "Báo lỗi chỉ gửi khi đã đồng ý", "Sentry dùng chung công tắc với sự kiện sử dụng; chưa đồng ý hoặc đã rút thì không khởi động Sentry."),
    ("#88", "Cách tính chỉ số", "M1–M11 là công thức chuẩn. Ngày theo giờ Việt Nam (UTC+7). Giữ chân tuần 4 là có ít nhất một sự kiện trong tuần 4; không có sự kiện mở ứng dụng. Mở bài thất bại không đo ở Bản 0 (thử nghiệm 1 đo trước khi phát hành). Xóa toàn bộ dữ liệu thì tạo mã cài đặt mới."),
]
