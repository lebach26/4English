import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — thanh tiến độ đọc
///
/// Hệ thống thiết kế 0.3.1, thành phần gốc `ReadingProgress`:
///
/// | Nơi | Hiển thị |
/// |---|---|
/// | Màn đọc | Vạch 3 px dưới thanh trên, accent trên rule, KHÔNG số (YC-10.2); theo cuộn 120 ms linear |
/// | Thẻ Đọc tiếp | Vạch 3 px, không số |
/// | Lịch sử, Chi tiết bài | Vạch 3 px kèm số phần trăm `caption` tabular; trang gốc ghi "khoảng N%"; đã đọc xong thì thay bằng chữ "Đã đọc xong" |
///
/// Mỗi màn nhiều nhất một con số tiến độ (YC-8.7), nên [showPercent] chỉ bật ở
/// Lịch sử và Chi tiết bài.
class ReadingProgress extends StatelessWidget {
  const ReadingProgress({
    required this.progress,
    this.isEstimate = false,
    this.showPercent = false,
    this.percentLabel,
    super.key,
  });

  /// 0 → 1.
  final double progress;

  /// Trang gốc: tiến độ là ước lượng nên vạch mờ hơn (YC-10.2).
  final bool isEstimate;

  final bool showPercent;

  /// Chuỗi đã định dạng sẵn từ Bảng chữ: `historyPercent` hoặc
  /// `historyPercentEstimate`.
  final String? percentLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final bar = ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.mark),
      child: Stack(
        children: [
          Container(height: AppBorder.progress, color: colors.rule),
          AnimatedFractionallySizedBox(
            duration: context.motion(AppMotion.progress),
            curve: AppMotion.linear,
            widthFactor: progress.clamp(0.0, 1.0),
            alignment: Alignment.centerLeft,
            child: Container(
              height: AppBorder.progress,
              color: isEstimate
                  ? colors.accent.withValues(alpha: 0.5)
                  : colors.accent,
            ),
          ),
        ],
      ),
    );

    if (!showPercent) {
      return bar;
    }

    return Row(
      children: [
        Expanded(child: bar),
        const SizedBox(width: AppSpace.s2),
        Text(
          percentLabel ?? '',
          style: AppType.caption.copyWith(
            color: colors.ink2,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
