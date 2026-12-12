import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Gaplai Design System — biểu tượng
///
/// Hệ thống thiết kế 0.3.1, mục "Biểu tượng và ô chữ cái": bộ Lucide (giấy
/// phép ISC), nét 1,75 ở lưới 24; cỡ 24, 18, 15 ([AppSize.icon],
/// [AppSize.iconS], [AppSize.iconXs]).
///
/// Bảng dưới đây đúng theo bảng ánh xạ "tên trong thiết kế → tên Lucide" của
/// tài liệu, nên khi tài liệu nhắc `gear` thì code gọi [AppIcons.gear].
///
/// Lưu ý một điểm lệch: Lucide ở đây là font biểu tượng nên nét đã nướng sẵn
/// (2 ở lưới 24) và không đổi được về 1,75; `play`, `pause` cũng là nét chứ
/// không tô đặc. Muốn đúng tuyệt đối thì phải chuyển sang SVG — để lại cho
/// vòng sau, đã ghi lại ở đây để không bị quên.
class AppIcons {
  const AppIcons._();

  /// Quay lại.
  static const IconData back = LucideIcons.chevronLeft;

  /// Đóng.
  static const IconData x = LucideIcons.x;

  /// Mũi tên của hàng có thể mở.
  static const IconData chev = LucideIcons.chevronRight;

  /// Mũi tên của điều khiển sắp xếp.
  static const IconData chevDown = LucideIcons.chevronDown;

  static const IconData search = LucideIcons.search;

  static const IconData plus = LucideIcons.plus;

  static const IconData check = LucideIcons.check;

  /// Tùy chỉnh hiển thị ở màn đọc.
  static const IconData aa = LucideIcons.aLargeSmall;

  /// Cài đặt.
  static const IconData gear = LucideIcons.settings;

  /// Tab "Hôm nay".
  static const IconData today = LucideIcons.calendarCheck;

  /// Tab "Sổ từ".
  static const IconData book = LucideIcons.bookOpen;

  /// Tab "Lịch sử".
  static const IconData clock = LucideIcons.clock;

  static const IconData share = LucideIcons.share;

  static const IconData link = LucideIcons.link;

  /// Dán từ khay nhớ tạm.
  static const IconData clip = LucideIcons.clipboard;

  static const IconData download = LucideIcons.download;

  /// Chỉ dùng khi ngoại tuyến.
  static const IconData wifi = LucideIcons.wifiOff;

  static const IconData device = LucideIcons.smartphone;

  static const IconData chart = LucideIcons.chartColumn;

  static const IconData ban = LucideIcons.ban;

  static const IconData lock = LucideIcons.lock;

  static const IconData info = LucideIcons.info;

  /// Cảnh báo, luôn kèm chữ.
  static const IconData alert = LucideIcons.triangleAlert;

  static const IconData trash = LucideIcons.trash2;

  static const IconData doc = LucideIcons.fileText;

  /// Dịch câu.
  static const IconData trans = LucideIcons.languages;

  /// Thử lại; cũng là biểu tượng của nút "Chưa nhớ".
  static const IconData refresh = LucideIcons.rotateCw;

  /// Mở trang gốc.
  static const IconData ext = LucideIcons.externalLink;

  static const IconData sparkle = LucideIcons.sparkles;

  /// Nút ⋯.
  static const IconData more = LucideIcons.ellipsis;

  static const IconData play = LucideIcons.play;

  static const IconData pause = LucideIcons.pause;
}
