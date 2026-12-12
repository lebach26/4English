/// Báo cáo lỗi có cổng đồng ý — requirements YC-6.1 (1.0), YC-6.7, #87.
///
/// - Cùng một sự đồng ý với sự kiện sử dụng: chưa đồng ý hoặc đã rút đồng ý
///   thì không gửi gì.
/// - Không gửi nội dung bài, câu, từ đã lưu hay link (YC-6.7): chỉ gửi loại
///   lỗi và vị trí trong mã, KHÔNG gửi thông điệp lỗi (thông điệp có thể chứa
///   link hoặc câu người dùng đang đọc).
/// - Không bao giờ ném lỗi ra chỗ gọi.
abstract class ErrorReporter {
  Future<void> report(Object error, StackTrace? stackTrace, {bool fatal});
}
