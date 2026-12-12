import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — vùng chạm 48 × 48
///
/// Hệ thống thiết kế 0.3.1, nguyên tắc "Chạm được thì đủ lớn":
///
/// > Vùng chạm từ 48 × 48, kể cả khi phần nhìn thấy là 32 hay 40.
///
/// Và mục Tiếp cận:
///
/// > phần nhìn thấy nhỏ hơn thì mở rộng vùng chạm (`MaterialTapTargetSize.padded`
/// > hoặc `SizedBox` 48). Ngoại lệ duy nhất: từ trong bài, vùng chạm là chiều
/// > cao dòng để không chồng lên từ bên cạnh.
///
/// Bọc widget nhỏ (viên chữ, nút biểu tượng, nút phát âm) để không phải nhớ
/// quy tắc này ở từng chỗ dùng. Kèm luôn phản hồi nhấn "thu 97%, 100 ms".
class AppTapTarget extends StatefulWidget {
  const AppTapTarget({
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.minSize = AppSize.touchMin,
    this.scaleOnPress = true,
    this.semanticsLabel,
    this.semanticsHint,
    this.semanticsSelected,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Mặc định 48; đặt lại khi thiết kế nói rõ con số khác.
  final double minSize;

  /// Tắt khi thành phần đã có hiệu ứng riêng (ví dụ hàng danh sách đổi nền).
  final bool scaleOnPress;

  final String? semanticsLabel;
  final String? semanticsHint;
  final bool? semanticsSelected;

  @override
  State<AppTapTarget> createState() => _AppTapTargetState();
}

class _AppTapTargetState extends State<AppTapTarget> {
  bool _pressed = false;

  bool get _enabled => widget.onTap != null || widget.onLongPress != null;

  @override
  Widget build(BuildContext context) {
    Widget child = widget.child;

    if (widget.scaleOnPress) {
      child = AnimatedScale(
        scale: _pressed && !context.reduceMotion ? 0.97 : 1,
        duration: AppMotion.press,
        curve: AppMotion.standard,
        child: child,
      );
    }

    return Semantics(
      button: widget.onTap != null,
      enabled: _enabled,
      label: widget.semanticsLabel,
      hint: widget.semanticsHint,
      selected: widget.semanticsSelected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        // Kích thước = max(cỡ của child, 48) và KHÔNG phình thêm.
        //
        // Đừng thay bằng `Container(alignment: …)`: khi có `alignment`,
        // Container dùng `RenderPositionedBox` và nó nở ra bằng
        // `constraints.biggest`. Đặt trong thanh dưới (ràng buộc lỏng, cao tới
        // cả màn hình) thì vùng chạm sẽ cao bằng màn hình và đẩy nội dung
        // xuống 0 px. `Center` với hai hệ số 1 thì co đúng theo child.
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: widget.minSize,
            minHeight: widget.minSize,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Gaplai Design System — nút chỉ có biểu tượng
///
/// Biểu tượng [AppSize.icon] (24) màu [AppColors.ink] trong vùng chạm 48.
/// Mọi nút dạng này PHẢI có nhãn trình đọc màn hình lấy từ Bảng chữ
/// (`a11yBack`, `a11yClose`, `a11ySettings`, `historyMoreA11y`…).
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    required this.icon,
    required this.onTap,
    required this.semanticsLabel,
    this.size = AppSize.icon,
    this.color,
    super.key,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String semanticsLabel;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return AppTapTarget(
      onTap: onTap,
      semanticsLabel: semanticsLabel,
      child: Icon(icon, size: size, color: color ?? context.colors.ink),
    );
  }
}
