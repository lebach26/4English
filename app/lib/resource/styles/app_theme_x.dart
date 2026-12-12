import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — lối đọc token trong widget
///
/// `app_tokens.dart` được sinh tự động nên không thêm hàm tiện ích vào đó
/// (Hệ thống thiết kế 0.3.1: "Không sửa tay trong CSS hay Dart"). Mọi tiện
/// ích đọc token nằm ở đây.
extension AppColorsX on BuildContext {
  /// Bộ màu của nền đang hiển thị (sáng, tối hoặc kem ở màn đọc).
  ///
  /// ```dart
  /// final colors = context.colors;
  /// Container(color: colors.surface);
  /// ```
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;

  /// Nền tối hay không — dùng để chọn đúng mức độ nổi (e2 sáng / e2 tối).
  bool get isDarkSurface => Theme.of(this).brightness == Brightness.dark;

  /// Độ nổi e1: chỉ cho tấm trượt.
  List<BoxShadow> get elevation1 => AppElevation.e1Light;

  /// Độ nổi e2: nút nổi, hộp thoại, thanh Hoàn tác, hộp tra nổi.
  List<BoxShadow> get elevation2 =>
      isDarkSurface ? AppElevation.e2Dark : AppElevation.e2Light;

  /// Người dùng đã bật "giảm chuyển động" ở hệ điều hành.
  ///
  /// Khi true, mọi hiệu ứng rút về [AppMotion.reduced] (120 ms, chỉ đổi độ mờ)
  /// hoặc hiện ngay.
  bool get reduceMotion => MediaQuery.maybeDisableAnimationsOf(this) ?? false;

  /// Thời lượng chuyển động đã tính tới "giảm chuyển động".
  Duration motion(Duration duration) =>
      reduceMotion ? AppMotion.reduced : duration;

  /// Trình đọc màn hình đang bật (TalkBack, VoiceOver).
  ///
  /// Đổi cách tra từ trong bài: mỗi đoạn là một điểm dừng, chạm hai lần mở
  /// danh sách viên chữ (Hệ thống thiết kế, mục "Tra từ bằng trình đọc màn
  /// hình").
  bool get screenReaderOn => MediaQuery.maybeAccessibleNavigationOf(this) ?? false;

  /// Hệ số cỡ chữ của hệ thống, kẹp trong khoảng 1,0–2,0 (NFR-10).
  ///
  /// Ở dưới [AppTextScaler] thì đọc thẳng hệ số gốc, vì `scale()` của thang
  /// này đã nén chữ lớn lại nên không suy ra được hệ số từ kết quả.
  double get systemTextFactor {
    final scaler = MediaQuery.textScalerOf(this);
    if (scaler is AppTextScaler) {
      return scaler.factor;
    }

    return (scaler.scale(100) / 100).clamp(1.0, 2.0);
  }

  /// Đã vượt ngưỡng 1,5 — ngưỡng chung của: tấm trượt mở thẳng 90%, hai nút
  /// cạnh nhau xếp dọc, nút nổi chỉ còn dấu +.
  bool get isLargeText => systemTextFactor >= 1.5;
}

/// Gaplai Design System — thang cỡ chữ giao diện
///
/// Hệ thống thiết kế 0.3.1, mục "Cỡ chữ lớn (tới 200%)":
///
/// > Theo hệ số của hệ thống, tối đa 2,0. Chữ lớn tăng chậm hơn:
/// > `cỡ mới = min(cỡ × hệ số, max(cỡ × 1,5; 32))`, nên chữ 15 thành 30,
/// > chữ 24 thành 36, chữ 30 thành 45. Làm bằng một TextScaler riêng bọc
/// > quanh hệ số của máy, đặt một lần ở gốc ứng dụng.
///
/// Chữ bài đọc KHÔNG đi qua thang này; người dùng chỉnh riêng 16–24 ở RD-03.
@immutable
class AppTextScaler extends TextScaler {
  const AppTextScaler({required this.factor});

  /// Hệ số do hệ điều hành báo, đã kẹp 1,0–2,0.
  final double factor;

  /// Trần riêng của nhãn thanh dưới (AppType.tab).
  static const double navLabelMax = 1.3;

  /// Ngưỡng đổi bố cục: tấm trượt 90%, hai nút xếp dọc, nút nổi thu chữ.
  static const double largeLayoutThreshold = 1.5;

  static AppTextScaler of(BuildContext context) => AppTextScaler(
        factor: (MediaQuery.textScalerOf(context).scale(100) / 100)
            .clamp(1.0, 2.0),
      );

  @override
  double scale(double fontSize) =>
      math.min(fontSize * factor, math.max(fontSize * 1.5, 32));

  @override
  double get textScaleFactor => factor;

  @override
  TextScaler clamp({double minScaleFactor = 0, double maxScaleFactor = 1}) =>
      AppTextScaler(factor: factor.clamp(minScaleFactor, maxScaleFactor));

  @override
  bool operator ==(Object other) =>
      other is AppTextScaler && other.factor == factor;

  @override
  int get hashCode => factor.hashCode;
}

/// Thang riêng cho nhãn thanh dưới: trần 1,3 (thanh cao lên theo chữ).
@immutable
class AppNavTextScaler extends TextScaler {
  const AppNavTextScaler({required this.factor});

  final double factor;

  static AppNavTextScaler of(BuildContext context) => AppNavTextScaler(
        factor: (MediaQuery.textScalerOf(context).scale(100) / 100)
            .clamp(1.0, AppTextScaler.navLabelMax),
      );

  @override
  double scale(double fontSize) => fontSize * factor;

  @override
  double get textScaleFactor => factor;

  @override
  TextScaler clamp({double minScaleFactor = 0, double maxScaleFactor = 1}) =>
      AppNavTextScaler(factor: factor.clamp(minScaleFactor, maxScaleFactor));

  @override
  bool operator ==(Object other) =>
      other is AppNavTextScaler && other.factor == factor;

  @override
  int get hashCode => factor.hashCode;
}
