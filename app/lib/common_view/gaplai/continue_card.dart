import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — thẻ Đọc tiếp
///
/// Hệ thống thiết kế 0.3.1:
///
/// > Nền `surface`, bo 20, đệm 16. Nhãn `overline` và nút ⋯ (vùng chạm 48).
/// > Ô chữ cái 34, tiêu đề `titleS`, nguồn `caption`. Câu `readQuote` với vạch
/// > trái 3 px màu `hlLine` và nhãn `caption`. Vạch tiến độ 3 px không số. Nút
/// > lớn đầy ngang.
///
/// Đúng MỘT bài (YC-8.9). Nút Đọc tiếp là thứ đặc duy nhất trong nội dung —
/// nên khi là người mới, nút "Bắt đầu đọc" dùng kiểu viền để nút nổi "Mở bài"
/// vẫn là thứ đỏ duy nhất.
class ContinueCard extends StatelessWidget {
  const ContinueCard({
    required this.overline,
    required this.domain,
    required this.title,
    required this.sourceLabel,
    required this.quote,
    required this.quoteLabel,
    required this.actionLabel,
    required this.onAction,
    required this.onMore,
    required this.moreSemanticsLabel,
    this.progress,
    this.isFirstRead = false,
    super.key,
  });

  /// `continueOverline` = "Đọc tiếp".
  final String overline;

  final String domain;

  /// Tối đa 3 dòng khi cỡ chữ lớn.
  final String title;

  /// `articleMeta(source, minutes)` hoặc chỉ tên nguồn.
  final String sourceLabel;

  /// Câu tại vị trí đọc, in bằng phông đọc ([AppType.readQuote]).
  final String quote;

  /// `continueStoppedHere`, `continueStoppedHereAway` hoặc
  /// `continueFirstSentence`.
  final String quoteLabel;

  /// `commonContinue` = "Đọc tiếp", hoặc `continueStart` = "Bắt đầu đọc".
  final String actionLabel;

  final VoidCallback onAction;
  final VoidCallback onMore;

  /// `continueMoreA11y`.
  final String moreSemanticsLabel;

  /// 0 → 1; `null` khi bài chưa đọc (chưa có tiến độ).
  final double? progress;

  /// Bài chưa đọc: nút dùng kiểu viền để không tranh với nút nổi.
  final bool isFirstRead;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: AppOverline(label: overline)),
              AppIconButton(
                icon: AppIcons.more,
                size: AppSize.iconS,
                color: colors.ink2,
                onTap: onMore,
                semanticsLabel: moreSemanticsLabel,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s2),
          Row(
            children: [
              SourceBadge(domain: domain),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.titleS.copyWith(color: colors.ink),
                    ),
                    Text(
                      sourceLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.caption.copyWith(color: colors.ink2),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Bài chỉ mở được ở trang gốc không có phần chữ: bỏ khối câu.
          if (quote.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s3),
            _Quote(text: quote, label: quoteLabel),
          ],
          const SizedBox(height: AppSpace.s3),
          if (progress != null) ...[
            ReadingProgress(progress: progress!),
            const SizedBox(height: AppSpace.s4),
          ],
          isFirstRead
              ? AppButton.secondary(
                  label: actionLabel,
                  onPressed: onAction,
                  isExpanded: true,
                )
              : AppButton.primary(
                  label: actionLabel,
                  onPressed: onAction,
                  isExpanded: true,
                ),
        ],
      ),
    );
  }
}

/// Câu tại vị trí đọc: vạch trái 3 px màu [AppColors.hlLine], nhãn
/// [AppType.caption] phía dưới.
class _Quote extends StatelessWidget {
  const _Quote({required this.text, required this.label});

  final String text;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.only(left: AppSpace.s3),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(
            color: colors.hlLine,
            width: AppBorder.progress,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            text,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppType.readQuote.copyWith(color: colors.ink),
          ),
          const SizedBox(height: AppSpace.s1),
          Text(
            label,
            style: AppType.overline.copyWith(color: colors.ink2),
          ),
        ],
      ),
    );
  }
}
