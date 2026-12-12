import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — khối Gặp lại (trên Hôm nay)
///
/// Hệ thống thiết kế 0.3.1:
///
/// > Viền 1 px `rule`, bo 20, đệm 16. Tiêu đề `titleS` và thời lượng `caption`.
/// > Tối đa 3 viên từ và "và N từ nữa". Hàng ô chữ cái 22. Nút viền thu gọn,
/// > đệm 24.
///
/// Là LỜI MỜI, không phải việc phải làm: khung viền, nút viền, viên từ KHÔNG
/// kèm nghĩa và KHÔNG chạm được. Số trên khối là số từ của lượt sắp mở
/// (YC-5.14), không phải tổng tồn.
class ReviewBlock extends StatelessWidget {
  const ReviewBlock({
    required this.title,
    required this.durationLabel,
    required this.words,
    required this.sourceDomains,
    required this.sourcesLabel,
    required this.startLabel,
    required this.onStart,
    this.moreLabel,
    this.semanticsLabel,
    super.key,
  });

  /// `reviewTitle(n)` = "Gặp lại N từ".
  final String title;

  /// `reviewDuration(minutes)` = "khoảng N phút".
  final String durationLabel;

  /// Tối đa 3 từ.
  final List<String> words;

  /// Tên miền của các bài đã đọc, hiện bằng ô chữ cái 22.
  final List<String> sourceDomains;

  /// `reviewSources(n)` = "từ N bài bạn đã đọc".
  final String sourcesLabel;

  /// `reviewStart` = "Bắt đầu".
  final String startLabel;

  final VoidCallback onStart;

  /// `reviewMore(n)` = "và N từ nữa".
  final String? moreLabel;

  /// `homeTimeA11y(n, minutes)`.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Cỡ chữ lớn: "Gặp lại N từ" và thời lượng xếp hai dòng.
    final stackHeader = context.isLargeText;

    final header = stackHeader
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppType.titleS.copyWith(color: colors.ink)),
              Text(
                durationLabel,
                style: AppType.caption.copyWith(color: colors.ink2),
              ),
            ],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppType.titleS.copyWith(color: colors.ink),
                ),
              ),
              Text(
                durationLabel,
                style: AppType.caption.copyWith(color: colors.ink2),
              ),
            ],
          );

    return Semantics(
      label: semanticsLabel,
      child: AppCard.outlined(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            header,
            const SizedBox(height: AppSpace.s3),
            Wrap(
              spacing: AppSpace.s2,
              runSpacing: AppSpace.s2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final word in words) AppWordChip(label: word),
                if (moreLabel != null)
                  Text(
                    moreLabel!,
                    style: AppType.caption.copyWith(color: colors.ink2),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.s3),
            Row(
              children: [
                for (final domain in sourceDomains)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpace.s1),
                    child: SourceBadge(domain: domain, size: SourceBadge.row),
                  ),
                const SizedBox(width: AppSpace.s1),
                Expanded(
                  child: Text(
                    sourcesLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.callout.copyWith(color: colors.ink2),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s3),
            // Nút viền THU GỌN (không đầy ngang) để không tranh với Đọc tiếp.
            Align(
              alignment: Alignment.centerLeft,
              child: AppButton.secondary(
                label: startLabel,
                onPressed: onStart,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Khối Gặp lại khi không có từ đến hạn.
///
/// High-fidelity 0.8, HM-01: "Không có từ đến lượt: một dòng, dấu tích xanh,
/// không số đếm, không nút (YC-8.1)."
class ReviewBlockDone extends StatelessWidget {
  const ReviewBlockDone({required this.message, super.key});

  /// `reviewNone` hoặc `reviewAllDone`.
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(AppIcons.check, size: AppSize.iconS, color: colors.ok),
        ),
        const SizedBox(width: AppSpace.s2),
        Expanded(
          child: Text(
            message,
            style: AppType.bodyS.copyWith(color: colors.ink2),
          ),
        ),
      ],
    );
  }
}
