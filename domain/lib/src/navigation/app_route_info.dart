import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_route_info.freezed.dart';

/// Các màn có thể điều hướng tới, đặt tên theo mã màn của Gaplai.
///
/// Bảng chuyển màn nằm ở Hệ thống thiết kế 0.3.1, mục "Chuyển màn và quay
/// lại". Ba tab (HM-01, VB-01, HS-01) KHÔNG có mặt ở đây: chúng là nội dung
/// của màn vỏ [AppRouteInfo.main], đổi tab bằng thanh dưới chứ không đẩy màn.
///
/// Các lớp phủ (tấm trượt LN-01, LK-01, LK-03, RD-03, VB-03, HS-02, DL-01 và
/// các menu ⋯) cũng không nằm ở đây: chúng mở bằng `showModalBottomSheet` /
/// `showDialog` ngay tại màn gọi, đúng như bảng chuyển màn mô tả.
@freezed
class AppRouteInfo with _$AppRouteInfo {
  /// Màn vỏ ba tab: Hôm nay · Sổ từ · Lịch sử.
  const factory AppRouteInfo.main() = _Main;

  /// OB-01 · Giới thiệu và xin đồng ý.
  const factory AppRouteInfo.onboardingConsent() = _OnboardingConsent;

  /// OB-02 · Hướng dẫn mở bài.
  const factory AppRouteInfo.onboardingShare() = _OnboardingShare;

  /// EN-01 · Đang mở bài.
  ///
  /// [via]: giá trị `method` của `article_opened` (OpenMethod.wire); `null` =
  /// không gửi sự kiện (chỗ mở không có trong đặc tả).
  const factory AppRouteInfo.articleOpening({
    required String url,
    required String articleId,
    required String domain,
    String? via,
  }) = _ArticleOpening;

  /// RD-01 · Đọc, chế độ đọc.
  ///
  /// [anchorSentence]: khi mở từ Chi tiết mục từ ("Mở bài"), cuộn thẳng tới
  /// câu gốc đó thay vì vị trí đang đọc dở (YC-5.3). `null` = mở ở vị trí
  /// resume như thường.
  const factory AppRouteInfo.reader({
    required String articleId,
    String? via,
    String? anchorSentence,
  }) = _Reader;

  /// RD-02 · Đọc trang gốc.
  const factory AppRouteInfo.readerOriginal({required String articleId}) =
      _ReaderOriginal;

  /// RV-01 · Gặp lại.
  ///
  /// [source]: nơi bắt đầu lượt — `home`, `finish_block`, `next_round` (YC-9).
  const factory AppRouteInfo.review({@Default('home') String source}) = _Review;

  /// RV-02 · Kết thúc lượt Gặp lại.
  const factory AppRouteInfo.reviewDone() = _ReviewDone;

  /// VB-02 · Chi tiết mục từ.
  const factory AppRouteInfo.entryDetail({required String itemId}) =
      _EntryDetail;

  /// ST-01 · Cài đặt.
  const factory AppRouteInfo.settings() = _Settings;

  /// Màn Hiển thị bài đọc (mở từ ST-01). Mở rộng ngoài thiết kế gốc: RD-03
  /// vốn chỉ là tấm trượt trong màn đọc, màn này cho chỉnh hiển thị từ Cài
  /// đặt kèm bài mẫu xem trước.
  const factory AppRouteInfo.readerDisplay() = _ReaderDisplay;

  /// Màn Mở bài nhanh (mở từ ST-01). Mở rộng ngoài thiết kế: vốn là tấm trượt
  /// chọn-xong-tự-đóng, đổi sang màn đẩy vào để nhất quán và có lối thoát rõ.
  const factory AppRouteInfo.quickOpen() = _QuickOpenSettings;

  /// ST-02 · Quyền riêng tư.
  const factory AppRouteInfo.privacy() = _Privacy;

  /// ST-03 · Giới thiệu và nguồn dữ liệu.
  const factory AppRouteInfo.about() = _About;

  /// ST-04 · Chính sách quyền riêng tư.
  const factory AppRouteInfo.policy() = _Policy;

  /// SX-01 · Tiện ích chia sẻ (iPhone).
  const factory AppRouteInfo.shareExtension() = _ShareExtension;

  /// LK-02 · Tra nhanh từ ứng dụng khác (Android).
  const factory AppRouteInfo.quickLookup() = _QuickLookup;
}
