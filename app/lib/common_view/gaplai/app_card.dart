import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — thẻ nền
///
/// Nguyên tắc "Tách lớp bằng nền, không bằng bóng": khối trong trang dùng
/// [AppColors.surface] hoặc viền mảnh; bóng chỉ cho tấm trượt (e1) và thứ nổi
/// (e2).
///
/// Bo góc theo cấp bậc: thẻ 20 ([AppRadius.card]), khối trong 16
/// ([AppRadius.inner]).
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.s4),
    this.radius = AppRadius.card,
    this.onTap,
    super.key,
  }) : variant = AppCardVariant.filled;

  /// Khối viền 1 px [AppColors.rule] — khối Gặp lại ở Hôm nay.
  const AppCard.outlined({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.s4),
    this.radius = AppRadius.card,
    this.onTap,
    super.key,
  }) : variant = AppCardVariant.outlined;

  /// Lớp nổi trên surface — nghĩa đang chọn, khung bản dịch
  /// ([AppColors.raised], bo [AppRadius.inner]).
  const AppCard.raised({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.s3),
    this.radius = AppRadius.inner,
    this.onTap,
    super.key,
  }) : variant = AppCardVariant.raised;

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final AppCardVariant variant;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final Color? background;
    final Border? border;

    switch (variant) {
      case AppCardVariant.filled:
        background = colors.surface;
        border = null;
      case AppCardVariant.outlined:
        background = null;
        border = Border.all(color: colors.rule, width: AppBorder.hairline);
      case AppCardVariant.raised:
        background = colors.raised;
        border = null;
    }

    final card = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: background,
        border: border,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: child,
    );

    if (onTap == null) {
      return card;
    }

    return AppTapTarget(onTap: onTap, scaleOnPress: false, child: card);
  }
}

enum AppCardVariant { filled, outlined, raised }

/// Gaplai Design System — nhãn nhóm viết hoa
///
/// [AppType.overline]: 12/600, letterSpacing 0,72, màu [AppColors.ink2].
/// Dùng cho "ĐỌC TIẾP", "HÔM NAY", "ĐỘNG TỪ", nhóm từ loại trong bảng tra.
class AppOverline extends StatelessWidget {
  const AppOverline({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: AppType.overline.copyWith(color: context.colors.ink2),
    );
  }
}

/// Gaplai Design System — tiêu đề nhóm thời gian
///
/// High-fidelity 0.8, VB-01: "tiêu đề nhóm nhỏ màu phụ, không số đếm, không
/// màu: chỉ để định hướng khi lướt".
///
/// Chữ: `groupToday`, `groupYesterday`, `groupThisWeek`, `groupEarlier`.
class AppGroupHeader extends StatelessWidget {
  const AppGroupHeader({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s5, bottom: AppSpace.s2),
      child: Text(
        label,
        style: AppType.caption.copyWith(color: context.colors.ink2),
      ),
    );
  }
}
