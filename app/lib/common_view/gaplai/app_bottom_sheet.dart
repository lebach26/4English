import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — tấm trượt
///
/// Hệ thống thiết kế 0.3.1, mục Bố cục chung:
///
/// > Bo trên 24, độ nổi e1, vạch nắm 36 × 5 với vùng chạm cao 48. Mở ở 50%;
/// > tự lên 90% khi nội dung dài hơn (nhiều nghĩa, có bản dịch, chọn từ bằng
/// > trình đọc màn hình) hoặc khi cỡ chữ hệ thống từ 1,5. Kéo xuống quá 30%
/// > hoặc chạm lớp phủ mờ để đóng. Thanh nút dính đáy tấm trượt.
///
/// Dùng ở: LN-01, LK-01, LK-03, RD-03, VB-03, HS-02, menu ⋯.
class AppBottomSheet extends StatelessWidget {
  const AppBottomSheet({
    required this.child,
    this.title,
    this.titleAction,
    this.bottomBar,
    this.showGrabHandle = true,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpace.s4),
    super.key,
  });

  final Widget child;

  /// [AppType.title] 20/600 — `openSheetTitle`, `displayTitle`, `editTitle`…
  final String? title;

  /// Nút chữ bên phải tiêu đề, ví dụ "Xong" ở RD-03.
  final Widget? titleAction;

  /// Thanh nút dính đáy tấm trượt (đã cộng vùng an toàn dưới).
  final Widget? bottomBar;

  final bool showGrabHandle;

  final EdgeInsetsGeometry padding;

  /// Điểm dừng mặc định của tấm trượt.
  static const double snapHalf = 0.5;

  /// Điểm dừng khi nội dung dài hoặc cỡ chữ từ 1,5.
  static const double snapFull = 0.9;

  /// Chọn điểm dừng khi mở: 90% nếu nội dung dài hoặc chữ lớn.
  static double initialSize(BuildContext context,
          {bool isLongContent = false}) =>
      isLongContent || context.isLargeText ? snapFull : snapHalf;

  /// Mở tấm trượt theo đúng quy tắc của thiết kế.
  ///
  /// Lớp phủ mờ dùng [AppColors.scrim] (10%) để vẫn đọc được câu đang tra.
  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool isLongContent = false,
    bool isScrollControlled = true,
  }) {
    final colors = context.colors;

    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      backgroundColor: Colors.transparent,
      barrierColor: colors.scrim,
      builder: builder,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Đẩy cả tấm lên trên bàn phím khi ô nhập trong tấm nhận tiêu điểm
    // (LN-01, VB-03) — "Ô nhập trong tấm trượt đẩy tấm lên trên bàn phím".
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: keyboard),
      child: _buildSheet(context, colors),
    );
  }

  Widget _buildSheet(BuildContext context, AppColors colors) {
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.large),
        ),
        boxShadow: context.elevation1,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showGrabHandle) const _GrabHandle(),
          // Hàng đầu hiện khi có tiêu đề HOẶC có nút ở đầu tấm. Bảng tra nhúng
          // trong màn đọc không có tiêu đề nhưng cần nút ✕, vì người dùng
          // trình đọc màn hình khó vuốt xuống để đóng.
          if (title != null || titleAction != null)
            Padding(
              // Khi ẩn vạch nắm, thêm đệm trên để tiêu đề không sát đỉnh tấm.
              padding: EdgeInsets.fromLTRB(
                AppSpace.s4,
                showGrabHandle ? 0 : AppSpace.s4,
                AppSpace.s4,
                AppSpace.s3,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: title == null
                        ? const SizedBox.shrink()
                        : Semantics(
                            header: true,
                            child: Text(
                              title!,
                              style: AppType.title.copyWith(color: colors.ink),
                            ),
                          ),
                  ),
                  if (titleAction != null) titleAction!,
                ],
              ),
            ),
          Flexible(child: Padding(padding: padding, child: child)),
          if (bottomBar != null)
            Padding(
              // Lề đáy tối thiểu AppSpace.s4 (16) để thanh nút không sát mép,
              // cộng thêm vùng an toàn khi máy có thanh điều hướng cử chỉ.
              // Dùng viewPadding + cộng tay thay vì SafeArea, vì SafeArea chèn
              // 0 trên máy không có gesture bar nên nút sát đáy.
              padding: EdgeInsets.fromLTRB(
                AppSpace.s4,
                AppSpace.s3,
                AppSpace.s4,
                AppSpace.s4 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              child: bottomBar!,
            )
          else
            SizedBox(
              height: AppSpace.s4 + MediaQuery.viewPaddingOf(context).bottom,
            ),
        ],
      ),
    );
  }
}

/// Vạch nắm 36 × 5, bo 3, màu [AppColors.rule]; vùng chạm cao 48.
class _GrabHandle extends StatelessWidget {
  const _GrabHandle();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      excludeSemantics: true,
      child: SizedBox(
        height: AppSize.touchMin,
        child: Center(
          child: Container(
            width: 36,
            height: 5,
            decoration: BoxDecoration(
              color: colors.rule,
              borderRadius: BorderRadius.circular(AppRadius.mark),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gaplai Design System — thanh hai nút ở đáy
///
/// Hệ thống thiết kế 0.3.1: "hai nút ngang nhau cách 8"; từ hệ số cỡ chữ 1,5
/// thì xếp dọc. Bảng tra xếp Lưu DƯỚI cùng (gần ngón cái); thanh chấm Gặp lại
/// xếp Nhớ TRÊN.
class AppButtonBar extends StatelessWidget {
  const AppButtonBar({
    required this.primary,
    required this.secondary,
    this.primaryLastWhenStacked = true,
    super.key,
  });

  /// Nút chính (Lưu, Nhớ).
  final Widget primary;

  /// Nút phụ (Dịch câu, Chưa nhớ).
  final Widget secondary;

  /// `true` = nút chính nằm dưới khi xếp dọc (bảng tra);
  /// `false` = nút chính nằm trên (thanh chấm Gặp lại).
  final bool primaryLastWhenStacked;

  @override
  Widget build(BuildContext context) {
    if (context.isLargeText) {
      final children =
          primaryLastWhenStacked ? [secondary, primary] : [primary, secondary];

      return Column(
        children: [
          children.first,
          const SizedBox(height: AppSpace.s2),
          children.last,
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: secondary),
        const SizedBox(width: AppSpace.s2),
        Expanded(child: primary),
      ],
    );
  }
}
