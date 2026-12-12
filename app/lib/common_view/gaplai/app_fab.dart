import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — nút nổi Mở bài
///
/// Hệ thống thiết kế 0.3.1:
///
/// > 58, tròn, accent, e2, biểu tượng 26. Có chữ: cao 58, đệm 16 và 20,
/// > "Mở bài". Phải 16, dưới 16 trên thanh dưới; dịch lên khi có thanh Hoàn tác.
///
/// Đây là NGOẠI LỆ DUY NHẤT của nguyên tắc "một điểm đặc mỗi màn" (#60).
/// Nút giữ chữ cho tới khi người dùng mở bài đầu tiên, rồi thu về dấu + trong
/// 200 ms (#61). Từ hệ số cỡ chữ 1,5 thì chỉ còn dấu +, nhãn trình đọc màn
/// hình giữ nguyên.
class AppFab extends StatelessWidget {
  const AppFab({
    required this.onTap,
    required this.semanticsLabel,
    this.label,
    super.key,
  });

  final VoidCallback onTap;

  /// `fabA11y` = "Mở bài mới".
  final String semanticsLabel;

  /// `fabLabel` = "Mở bài". `null` = chỉ còn dấu +.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Từ hệ số 1,5 chỉ còn dấu +.
    final showLabel = label != null && !context.isLargeText;

    return AppTapTarget(
      onTap: onTap,
      semanticsLabel: semanticsLabel,
      child: AnimatedSize(
        duration: context.motion(AppMotion.base),
        curve: AppMotion.standard,
        child: Container(
          height: AppSize.fab,
          padding: showLabel
              ? const EdgeInsets.only(left: AppSpace.s4, right: AppSpace.s5)
              : EdgeInsets.zero,
          width: showLabel ? null : AppSize.fab,
          decoration: BoxDecoration(
            color: colors.accent,
            borderRadius:
                BorderRadius.circular(showLabel ? AppRadius.pill : AppSize.fab),
            boxShadow: context.elevation2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(AppIcons.plus, size: 26, color: colors.onAccent),
              if (showLabel) ...[
                const SizedBox(width: AppSpace.s2),
                Text(
                  label!,
                  style: AppType.label.copyWith(color: colors.onAccent),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
