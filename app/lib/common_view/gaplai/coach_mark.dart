import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — gợi ý tại chỗ
///
/// Hệ thống thiết kế 0.3.1, thành phần gốc `CoachMark`:
///
/// > Chỉ ở bài mẫu lần đầu, một lần duy nhất (YC-7.4). Bong bóng nền `ink`,
/// > chữ `bg`, bo 12, mũi tên chỉ vào một từ chọn sẵn (nền `accentSoft`). Tắt
/// > khi chạm bất kỳ đâu; không có nút Tiếp.
///
/// Chữ: `coachTapWord`, `coachDismiss`.
class CoachMark extends StatelessWidget {
  const CoachMark({
    required this.message,
    required this.dismissHint,
    this.arrowAlignment = CoachMarkArrow.bottomLeft,
    super.key,
  });

  /// `coachTapWord`.
  final String message;

  /// `coachDismiss` = "Chạm bất kỳ đâu để ẩn".
  final String dismissHint;

  final CoachMarkArrow arrowAlignment;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final bubble = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s3,
        vertical: AppSpace.s3,
      ),
      decoration: BoxDecoration(
        color: colors.ink,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message, style: AppType.bodyS.copyWith(color: colors.bg)),
          const SizedBox(height: AppSpace.s1),
          Text(
            dismissHint,
            style: AppType.caption.copyWith(
              color: colors.bg.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );

    final arrow = CustomPaint(
      size: const Size(14, 7),
      painter: _ArrowPainter(color: colors.ink),
    );

    return Column(
      crossAxisAlignment: arrowAlignment == CoachMarkArrow.bottomLeft
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        bubble,
        Padding(
          padding: const EdgeInsets.only(left: AppSpace.s6, right: AppSpace.s6),
          child: arrow,
        ),
      ],
    );
  }
}

enum CoachMarkArrow { bottomLeft, bottomRight }

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();

    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ArrowPainter oldDelegate) => oldDelegate.color != color;
}
