/// Chín chuỗi thuộc NỀN TẢNG, không nằm trong `app_vi.arb`.
///
/// `copy/copy_source.py` đánh chúng là `x-kind: "system"` và `build_copy.py`
/// cố ý không đưa vào ARB: đây là chữ của tiện ích chia sẻ iOS, của mục trong
/// menu chọn chữ Android và của tên ứng dụng — chỗ đọc chúng là
/// `Info.plist` / `strings.xml`, không phải gen-l10n. Vì thế Bảng chữ đếm 403
/// mục trong khi ARB chỉ có 394.
///
/// Khi làm phần native thật thì chuyển các chuỗi này sang tài nguyên của từng
/// nền tảng và xóa file này. Giữ ở đây để màn SX-01 và LK-02 dựng được hình mà
/// không phải gõ chữ cứng vào widget.
///
/// Chữ lấy NGUYÊN VĂN từ `copy/copy_source.py`.
class SystemCopy {
  const SystemCopy._();

  /// Tên làm việc của ứng dụng (quyết định #64, còn chờ kiểm tra trùng tên).
  static const String appName = 'Gaplai';

  /// RD-02 · mục thêm vào menu chọn chữ của trang gốc; "Sao chép", "Chọn hết"
  /// là chữ của hệ điều hành.
  static const String selectionLookup = 'Tra từ';

  /// Mục trong menu chọn chữ của Android (PROCESS_TEXT) — YC-1.12.
  static const String processTextLabel = 'Tra bằng $appName';

  /// SX-01 · góc trên trái của tiện ích chia sẻ.
  static const String shareExtCancel = 'Hủy';

  /// SX-01 · góc trên phải và nút chính.
  static const String shareExtDone = 'Xong';

  /// SX-01 · câu đậm sau khi thêm bài (YC-1.1).
  static const String shareExtAdded = 'Đã thêm vào Đang đọc';

  /// SX-01 · câu thường (YC-1.1, YC-8.9).
  static const String shareExtBody =
      'Mở $appName để đọc. Bài sẽ chờ ở thẻ Đọc tiếp.';

  /// SX-01 · khi link đã có trong lịch sử (YC-10.4).
  static const String shareExtAlready =
      'Bài này đã có trong Lịch sử. Mở $appName để đọc tiếp đúng chỗ.';

  /// SX-01 · khi nội dung chia sẻ không có link (YC-1.2).
  static const String shareExtNoLink =
      'Không tìm thấy link trong nội dung được chia sẻ.';
}
