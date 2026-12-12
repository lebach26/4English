import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — khung xương khi đang mở bài
///
/// Hệ thống thiết kế 0.3.1 chốt lại chỗ lệch giữa hai nguồn:
///
/// > High-fidelity dùng khung xương, prototype dùng vòng xoay → Khung xương có
/// > hình bài và vạch tải chạy.
///
/// Lý do: "Thấy nhanh hơn và biết trước bài sẽ hiện thế nào." Hiệu ứng ánh sáng
/// lướt chỉ chạy khi đang tải; giảm chuyển động thì vạch tĩnh, không ánh sáng
/// lướt.
class ReaderSkeleton extends StatelessWidget {
  const ReaderSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Hình tiêu đề.
        SkeletonLine(height: 26, widthFactor: 0.9),
        SizedBox(height: AppSpace.s2),
        SkeletonLine(height: 26, widthFactor: 0.6),
        SizedBox(height: AppSpace.s6),
        // Hình đoạn văn.
        SkeletonLine(widthFactor: 1),
        SizedBox(height: AppSpace.s2),
        SkeletonLine(widthFactor: 1),
        SizedBox(height: AppSpace.s2),
        SkeletonLine(widthFactor: 0.82),
        SizedBox(height: AppSpace.s5),
        SkeletonLine(widthFactor: 1),
        SizedBox(height: AppSpace.s2),
        SkeletonLine(widthFactor: 0.95),
        SizedBox(height: AppSpace.s2),
        SkeletonLine(widthFactor: 0.7),
      ],
    );
  }
}

/// Một vạch giữ chỗ của khung xương.
class SkeletonLine extends StatelessWidget {
  const SkeletonLine({
    required this.widthFactor,
    this.height = AppSpace.s4,
    super.key,
  });

  final double widthFactor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: widthFactor,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppRadius.mark),
        ),
      ),
    );
  }
}

/// Vạch tải chạy, nằm cùng vị trí với vạch tiến độ đọc sắp hiện.
///
/// Vạch chạy 1,2 s lặp; giảm chuyển động thì vạch tĩnh.
class LoadingBar extends StatefulWidget {
  const LoadingBar({super.key});

  @override
  State<LoadingBar> createState() => _LoadingBarState();
}

class _LoadingBarState extends State<LoadingBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (context.reduceMotion) {
      return Container(height: AppBorder.progress, color: colors.rule);
    }

    return SizedBox(
      height: AppBorder.progress,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.mark),
        child: ColoredBox(
          color: colors.rule,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => FractionallySizedBox(
              alignment: Alignment(_controller.value * 2 - 1, 0),
              widthFactor: 0.35,
              child: ColoredBox(color: colors.accent),
            ),
          ),
        ),
      ),
    );
  }
}
