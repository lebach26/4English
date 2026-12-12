import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — hàng bài (Lịch sử)
///
/// Hệ thống thiết kế 0.3.1, thành phần gốc `ArticleRow`:
///
/// > Ô chữ cái nguồn 34; tiêu đề `bodyStrong` tối đa 2 dòng; dòng phụ nguồn ·
/// > số từ đã lưu; vạch tiến độ kèm phần trăm; nút ⋯ mở HS-02. Bản 0 không có
/// > vuốt để xóa.
///
/// Nhấn: nền đổi sang `surface` 150 ms, không thu tỷ lệ.
class ArticleRow extends StatefulWidget {
  const ArticleRow({
    required this.domain,
    required this.title,
    required this.meta,
    required this.onTap,
    required this.onMore,
    required this.moreSemanticsLabel,
    this.progress,
    this.progressLabel,
    this.isDone = false,
    this.doneLabel,
    super.key,
  });

  /// Tên miền gốc — nguồn của ô chữ cái và màu của nó.
  final String domain;

  /// Bài không có tiêu đề thì truyền tên miền (ca biên của Hệ thống thiết kế).
  final String title;

  /// `historyRowMeta(domain, n)`.
  final String meta;

  final VoidCallback onTap;
  final VoidCallback onMore;

  /// `a11yMoreArticle`.
  final String moreSemanticsLabel;

  /// 0 → 1; `null` khi không hiện vạch.
  final double? progress;

  /// `historyPercent(percent)` hoặc `historyPercentEstimate(percent)`.
  final String? progressLabel;

  /// Đã đọc xong thì thay vạch bằng chữ.
  final bool isDone;

  /// `filterDone` = "Đã đọc xong".
  final String? doneLabel;

  @override
  State<ArticleRow> createState() => _ArticleRowState();
}

class _ArticleRowState extends State<ArticleRow> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: context.motion(AppMotion.fast),
        curve: AppMotion.standard,
        constraints: const BoxConstraints(minHeight: 56 + AppSpace.s4),
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
        decoration: BoxDecoration(
          color: _pressed ? colors.surface : colors.bg,
          border: Border(
            bottom: BorderSide(color: colors.rule, width: AppBorder.hairline),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SourceBadge(domain: widget.domain),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.bodyStrong.copyWith(color: colors.ink),
                  ),
                  const SizedBox(height: AppSpace.s1),
                  Text(
                    widget.meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.caption.copyWith(color: colors.ink2),
                  ),
                  const SizedBox(height: AppSpace.s2),
                  if (widget.isDone)
                    Text(
                      widget.doneLabel ?? '',
                      style: AppType.caption.copyWith(color: colors.ok),
                    )
                  else if (widget.progress != null)
                    ReadingProgress(
                      progress: widget.progress!,
                      showPercent: widget.progressLabel != null,
                      percentLabel: widget.progressLabel,
                    ),
                ],
              ),
            ),
            AppIconButton(
              icon: AppIcons.more,
              color: colors.ink2,
              onTap: widget.onMore,
              semanticsLabel: widget.moreSemanticsLabel,
            ),
          ],
        ),
      ),
    );
  }
}

/// Gaplai Design System — hàng từ (Sổ từ)
///
/// Hệ thống thiết kế 0.3.1, thành phần gốc `VocabRow`:
///
/// > Từ `bodyStrong`, nhãn "cụm" nếu là cụm; dòng phụ nghĩa đã chọn của câu mới
/// > nhất · số câu gốc; KHÔNG nhãn đến hạn (YC-8.7). Cao từ 56.
///
/// Sổ từ là nơi tra lại, không phải danh sách việc phải làm — nên lịch Gặp lại
/// chỉ hiện ở Hôm nay và Chi tiết mục từ.
class VocabRow extends StatefulWidget {
  const VocabRow({
    required this.word,
    required this.meta,
    required this.onTap,
    this.phraseTag,
    super.key,
  });

  final String word;

  /// `vocabRowMeta(gloss, n)`.
  final String meta;

  final VoidCallback onTap;

  /// `vocabPhraseTag` = "cụm"; `null` nếu là một từ đơn.
  final String? phraseTag;

  @override
  State<VocabRow> createState() => _VocabRowState();
}

class _VocabRowState extends State<VocabRow> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: context.motion(AppMotion.fast),
        curve: AppMotion.standard,
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
        decoration: BoxDecoration(
          color: _pressed ? colors.surface : colors.bg,
          border: Border(
            bottom: BorderSide(color: colors.rule, width: AppBorder.hairline),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          widget.word,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              AppType.bodyStrong.copyWith(color: colors.ink),
                        ),
                      ),
                      if (widget.phraseTag != null) ...[
                        const SizedBox(width: AppSpace.s2),
                        AppTag(label: widget.phraseTag!),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.callout.copyWith(color: colors.ink2),
                  ),
                ],
              ),
            ),
            Icon(AppIcons.chev, size: AppSize.iconS, color: colors.inkFaint),
          ],
        ),
      ),
    );
  }
}
