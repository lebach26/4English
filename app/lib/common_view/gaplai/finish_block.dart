import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — khối Xong bài
///
/// Hệ thống thiết kế 0.3.1:
///
/// > Đường kẻ trên, dấu tích 44 trên nền `okSoft`, `headline`, `callout`, viên
/// > từ, nút lớn chính và nút trung tính.
/// > Nằm trong dòng chảy của bài, KHÔNG bật lên. Không số chữ, số phút.
///
/// High-fidelity 0.8, RD-01 cuối bài: "Nói về điều đáng vui nhất: những từ bạn
/// từng lưu đã gặp lại trong một bài thật. Đây là lý do của cái tên Gaplai."
class FinishBlock extends StatelessWidget {
  const FinishBlock({
    required this.title,
    required this.onReview,
    required this.reviewLabel,
    required this.secondaryLabel,
    required this.onSecondary,
    this.metLabel,
    this.metWords = const [],
    this.newLabel,
    this.newWords = const [],
    this.markDoneLabel,
    this.onMarkDone,
    this.isEndOnly = false,
    super.key,
  });

  /// `finTitle` = "Xong bài", hoặc `finTitleEnd` = "Hết bài".
  final String title;

  /// `finReview(n, minutes)`.
  final String reviewLabel;

  final VoidCallback onReview;

  /// `finOpenNew` hoặc `finHome`.
  final String secondaryLabel;

  final VoidCallback onSecondary;

  /// `finMet(n)` = "Trong bài này bạn gặp lại N từ đã lưu:".
  final String? metLabel;

  final List<String> metWords;

  /// `finNew(n)` = "Lưu thêm N từ mới:".
  final String? newLabel;

  final List<String> newWords;

  /// `finMarkDone` = "Đánh dấu đã đọc xong" — chỉ khi bài quá ngắn để cuộn tới
  /// 90% (ca biên "Bài rất ngắn").
  final String? markDoneLabel;

  final VoidCallback? onMarkDone;

  /// `true` = chưa đủ 90%: tiêu đề "Hết bài" và nút đánh dấu.
  final bool isEndOnly;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.only(top: AppSpace.s4),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colors.rule, width: AppBorder.hairline),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CheckBadge(isMuted: isEndOnly),
          const SizedBox(height: AppSpace.s2 + 2),
          Text(title, style: AppType.headline.copyWith(color: colors.ink)),
          const SizedBox(height: AppSpace.s1 + 2),
          if (metLabel != null) ...[
            Text(
              metLabel!,
              style: AppType.callout.copyWith(color: colors.ink2),
            ),
            const SizedBox(height: AppSpace.s2),
            _Words(words: metWords),
            const SizedBox(height: AppSpace.s3),
          ],
          if (newLabel != null) ...[
            Text(
              newLabel!,
              style: AppType.callout.copyWith(color: colors.ink2),
            ),
            const SizedBox(height: AppSpace.s2),
            _Words(words: newWords),
            const SizedBox(height: AppSpace.s3),
          ],
          if (isEndOnly && markDoneLabel != null && onMarkDone != null) ...[
            AppButton.secondary(
              label: markDoneLabel!,
              onPressed: onMarkDone,
              isExpanded: true,
            ),
            const SizedBox(height: AppSpace.s2),
          ],
          AppButton.primary(
            label: reviewLabel,
            onPressed: onReview,
            isExpanded: true,
          ),
          const SizedBox(height: AppSpace.s2),
          AppButton.neutral(
            label: secondaryLabel,
            onPressed: onSecondary,
            isExpanded: true,
          ),
        ],
      ),
    );
  }
}

/// Dấu tích 44 trên nền [AppColors.okSoft]; phóng 0,85 → 1 trong 220 ms.
class _CheckBadge extends StatelessWidget {
  const _CheckBadge({required this.isMuted});

  final bool isMuted;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final badge = Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isMuted ? colors.surface : colors.okSoft,
        shape: BoxShape.circle,
      ),
      child: Icon(
        AppIcons.check,
        size: AppSize.icon,
        color: isMuted ? colors.ink2 : colors.ok,
      ),
    );

    if (isMuted || context.reduceMotion) {
      return badge;
    }

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.85, end: 1),
      duration: AppMotion.saveMark,
      curve: AppMotion.decelerate,
      builder: (context, value, child) => Opacity(
        opacity: ((value - 0.85) / 0.15).clamp(0.0, 1.0),
        child: Transform.scale(scale: value, child: child),
      ),
      child: badge,
    );
  }
}

class _Words extends StatelessWidget {
  const _Words({required this.words});

  final List<String> words;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpace.s2,
      runSpacing: AppSpace.s2,
      children: [for (final word in words) AppWordChip(label: word)],
    );
  }
}
