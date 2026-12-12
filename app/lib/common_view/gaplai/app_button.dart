import 'package:flutter/material.dart';

import '../../app.dart';

/// Biến thể nút của Gaplai.
///
/// Tên trùng với lớp CSS trong Hệ thống thiết kế 0.3.1 (`x-btn.pri`,
/// `x-btn.sec`…) để đối chiếu nhanh giữa thiết kế và code.
enum AppButtonVariant {
  /// `pri` — nền [AppColors.accent], chữ [AppColors.onAccent].
  ///
  /// Mỗi màn chỉ được có MỘT nút dạng này trong nội dung; ngoại lệ duy nhất
  /// là nút nổi Mở bài ([AppFab]).
  primary,

  /// `sec` — viền 1,5 [AppColors.accent], chữ accent, nền trong suốt.
  secondary,

  /// `neu` — nền [AppColors.surface], chữ [AppColors.ink], biểu tượng ink2.
  neutral,

  /// `okq` — nền [AppColors.okSoft], chữ ink, biểu tượng [AppColors.ok].
  ///
  /// Chỉ dùng cho nút "Nhớ" ở thanh chấm: cùng cỡ, cùng độ nặng với "Chưa
  /// nhớ" (YC-5.7, quyết định #80).
  ok,

  /// `ter` — nút chữ màu accent, cao 44, đệm ngang 12.
  tertiary,

  /// `del` — nút chữ màu [AppColors.danger], cao 44.
  delete,

  /// Nền [AppColors.danger] — chỉ cho bước xác nhận xóa (DL-01).
  dangerFilled,
}

/// Cỡ nút.
enum AppButtonSize {
  /// Cao 50, bo 12, chữ 15/600 — mặc định.
  large,

  /// Cao 40, bo 10, chữ 14/600 — nút trong ô nhập, nút thu gọn.
  small,
}

/// Gaplai Design System — nút
///
/// Hệ thống thiết kế 0.3.1, mục "Thành phần và trạng thái":
///
/// > Lớn 50 bo 12; nhỏ 40 bo 10; nút chữ 44. Vùng chạm luôn 48.
/// > Nhấn: thu 97% và đậm 8%, 100 ms. Vô hiệu: mờ 40%, vẫn đọc được.
/// > Đang tải: vòng xoay thay biểu tượng, giữ nguyên độ rộng.
///
/// Dùng cho: "Đọc tiếp" (primary), "Dịch câu" (secondary), "Chưa nhớ"
/// (neutral), "Nhớ" (ok), "Mở bài mẫu" (tertiary), "Xóa mục" (delete),
/// "Xóa toàn bộ" (dangerFilled).
class AppButton extends StatefulWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.large,
    this.icon,
    this.isLoading = false,
    this.isExpanded = false,
    this.semanticsLabel,
    super.key,
  });

  /// Nút chính: "Đọc tiếp", "Lưu".
  const AppButton.primary({
    required this.label,
    required this.onPressed,
    this.size = AppButtonSize.large,
    this.icon,
    this.isLoading = false,
    this.isExpanded = false,
    this.semanticsLabel,
    super.key,
  }) : variant = AppButtonVariant.primary;

  /// Nút viền: "Dịch câu", "Bắt đầu", "Thử lại".
  const AppButton.secondary({
    required this.label,
    required this.onPressed,
    this.size = AppButtonSize.large,
    this.icon,
    this.isLoading = false,
    this.isExpanded = false,
    this.semanticsLabel,
    super.key,
  }) : variant = AppButtonVariant.secondary;

  /// Nút trung tính: "Mở bài mới", "Chưa nhớ", "Để sau".
  const AppButton.neutral({
    required this.label,
    required this.onPressed,
    this.size = AppButtonSize.large,
    this.icon,
    this.isLoading = false,
    this.isExpanded = false,
    this.semanticsLabel,
    super.key,
  }) : variant = AppButtonVariant.neutral;

  /// Nút chữ: "Mở bài mẫu", "Bỏ qua", "Chọn từ khác".
  const AppButton.text({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.isExpanded = false,
    this.semanticsLabel,
    super.key,
  })  : variant = AppButtonVariant.tertiary,
        size = AppButtonSize.large;

  /// Nút chữ màu đỏ sẫm: "Xóa mục", "Xóa toàn bộ lịch sử".
  const AppButton.delete({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.isExpanded = false,
    this.semanticsLabel,
    super.key,
  })  : variant = AppButtonVariant.delete,
        size = AppButtonSize.large;

  final String label;

  /// `null` = vô hiệu (mờ 40%, vẫn đọc được).
  final VoidCallback? onPressed;

  final AppButtonVariant variant;
  final AppButtonSize size;

  /// Biểu tượng 18 ([AppSize.iconS]) đứng trước chữ.
  final IconData? icon;

  /// Vòng xoay thay biểu tượng, giữ nguyên độ rộng.
  final bool isLoading;

  /// Chiếm hết chiều ngang (nút trong thẻ, thanh nút ở đáy).
  final bool isExpanded;

  final String? semanticsLabel;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = _resolveStyle(colors);
    final height = _resolveHeight();

    Widget content = Row(
      mainAxisSize: widget.isExpanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.isLoading)
          _Spinner(color: style.iconColor)
        else if (widget.icon != null)
          Icon(widget.icon, size: AppSize.iconS, color: style.iconColor),
        if (widget.isLoading || widget.icon != null)
          const SizedBox(width: AppSpace.s2),
        Flexible(
          child: Text(
            widget.label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: _resolveTextStyle().copyWith(color: style.labelColor),
          ),
        ),
      ],
    );

    // KHÔNG đặt `alignment` ở đây: Container có alignment sẽ nở ra bằng
    // `constraints.biggest`, làm nút không-đầy-ngang vẫn chiếm hết chiều rộng.
    // Việc căn giữa chữ đã do `mainAxisAlignment` của Row lo.
    content = AnimatedContainer(
      duration: context.motion(AppMotion.fast),
      curve: AppMotion.standard,
      height: height,
      padding: EdgeInsets.symmetric(horizontal: _resolvePadding()),
      decoration: BoxDecoration(
        color: _pressed && style.background != null
            ? _darken(style.background!)
            : style.background,
        borderRadius: BorderRadius.circular(_resolveRadius()),
        border: style.borderColor == null
            ? null
            : Border.all(color: style.borderColor!, width: AppBorder.control),
      ),
      child: content,
    );

    // Nhấn: thu 97%, 100 ms. Giảm chuyển động thì chỉ đổi nền.
    content = AnimatedScale(
      scale: _pressed && !context.reduceMotion ? 0.97 : 1,
      duration: AppMotion.press,
      curve: AppMotion.standard,
      child: content,
    );

    // Vô hiệu: mờ 40%.
    content = Opacity(opacity: _enabled ? 1 : 0.4, child: content);

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.semanticsLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
        onTap: _enabled ? widget.onPressed : null,
        // Vùng chạm luôn từ 48 × 48 dù phần nhìn thấy là 40 hay 44 (NFR-15).
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.touchMin),
          child: Align(
            widthFactor: widget.isExpanded ? null : 1,
            child: content,
          ),
        ),
      ),
    );
  }

  double _resolveHeight() {
    switch (widget.variant) {
      case AppButtonVariant.tertiary:
      case AppButtonVariant.delete:
        return 44;
      case AppButtonVariant.primary:
      case AppButtonVariant.secondary:
      case AppButtonVariant.neutral:
      case AppButtonVariant.ok:
      case AppButtonVariant.dangerFilled:
        return widget.size == AppButtonSize.small
            ? AppSize.buttonSm
            : AppSize.button;
    }
  }

  double _resolveRadius() {
    switch (widget.variant) {
      case AppButtonVariant.tertiary:
      case AppButtonVariant.delete:
        return AppRadius.sm;
      case AppButtonVariant.primary:
      case AppButtonVariant.secondary:
      case AppButtonVariant.neutral:
      case AppButtonVariant.ok:
      case AppButtonVariant.dangerFilled:
        return widget.size == AppButtonSize.small
            ? AppRadius.sm
            : AppRadius.control;
    }
  }

  double _resolvePadding() {
    switch (widget.variant) {
      case AppButtonVariant.tertiary:
      case AppButtonVariant.delete:
        return AppSpace.s3;
      case AppButtonVariant.primary:
      case AppButtonVariant.secondary:
      case AppButtonVariant.neutral:
      case AppButtonVariant.ok:
      case AppButtonVariant.dangerFilled:
        return widget.size == AppButtonSize.small
            ? AppSpace.s4
            : AppSpace.s5;
    }
  }

  TextStyle _resolveTextStyle() =>
      widget.size == AppButtonSize.small ? AppType.callout : AppType.label;

  _AppButtonStyle _resolveStyle(AppColors colors) {
    switch (widget.variant) {
      case AppButtonVariant.primary:
        return _AppButtonStyle(
          background: colors.accent,
          labelColor: colors.onAccent,
          iconColor: colors.onAccent,
        );
      case AppButtonVariant.secondary:
        return _AppButtonStyle(
          borderColor: colors.accent,
          labelColor: colors.accent,
          iconColor: colors.accent,
        );
      case AppButtonVariant.neutral:
        return _AppButtonStyle(
          background: colors.surface,
          labelColor: colors.ink,
          iconColor: colors.ink2,
        );
      case AppButtonVariant.ok:
        return _AppButtonStyle(
          background: colors.okSoft,
          labelColor: colors.ink,
          iconColor: colors.ok,
        );
      case AppButtonVariant.tertiary:
        return _AppButtonStyle(
          labelColor: colors.accent,
          iconColor: colors.accent,
        );
      case AppButtonVariant.delete:
        return _AppButtonStyle(
          labelColor: colors.danger,
          iconColor: colors.danger,
        );
      case AppButtonVariant.dangerFilled:
        return _AppButtonStyle(
          background: colors.danger,
          labelColor: colors.onDanger,
          iconColor: colors.onDanger,
        );
    }
  }

  /// Nhấn làm nền đậm thêm 8% (`filter: brightness(.92)`).
  Color _darken(Color color) =>
      Color.alphaBlend(Colors.black.withValues(alpha: 0.08), color);
}

@immutable
class _AppButtonStyle {
  const _AppButtonStyle({
    required this.labelColor,
    required this.iconColor,
    this.background,
    this.borderColor,
  });

  final Color labelColor;
  final Color iconColor;
  final Color? background;
  final Color? borderColor;
}

/// Vòng xoay 16 trong nút: giữ nguyên độ rộng nút khi đang tải.
class _Spinner extends StatelessWidget {
  const _Spinner({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppSpace.s4,
      height: AppSpace.s4,
      child: CircularProgressIndicator(
        strokeWidth: AppBorder.mark,
        color: color,
      ),
    );
  }
}
