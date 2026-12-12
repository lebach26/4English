import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:resources/resources.dart';

import '../../app.dart';

/// HS-02 · Chi tiết bài (tấm trượt từ nút ⋯)
///
/// High-fidelity 0.8, HS-02:
///
/// > Đầu tấm trượt nhắc lại bài bằng ô chữ cái, tiêu đề và nguồn. Tiến độ và
/// > thời điểm đọc. Các từ đã lưu từ bài hiện bằng viên có dấu tô: chạm để mở
/// > chi tiết mục từ. Xóa ở dòng riêng, chữ đỏ sẫm, nói rõ từ đã lưu không mất
/// > (YC-10.8).
class ArticleDetailSheet extends StatefulWidget {
  const ArticleDetailSheet({required this.article, super.key});

  final Article article;

  @override
  State<ArticleDetailSheet> createState() => _ArticleDetailSheetState();
}

class _ArticleDetailSheetState extends State<ArticleDetailSheet> {
  final _articles = GetIt.instance.get<ArticleRepository>();
  final _learning = GetIt.instance.get<LearningRepository>();
  final _navigator = GetIt.instance.get<AppNavigator>();

  late Article _article = widget.article;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final article = _article;
    final percent = (article.progress * 100).round();
    final now = DateTime.now();
    // Các mục đã lưu từ bài này (YC-10.7).
    final saved = _learning.items
        .where((i) => i.sentences.any((s) => s.articleId == article.id))
        .toList()
      ..sort((a, b) => a.lemma.compareTo(b.lemma));
    final isOriginal = article.display == ArticleDisplay.original;

    return AppBottomSheet(
      bottomBar: AppButton.primary(
        label: article.isDone
            ? S.current.articleReopen
            : S.current.commonContinue,
        onPressed: () {
          Navigator.of(context).pop();
          ArticleLauncher().openArticle(article, via: OpenMethod.history);
        },
        isExpanded: true,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SourceBadge(domain: article.domain),
                const SizedBox(width: AppSpace.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        article.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.titleS.copyWith(color: colors.ink),
                      ),
                      Text(
                        article.domain,
                        style: AppType.caption.copyWith(color: colors.ink2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s4),
            ReadingProgress(
              progress: article.progress,
              isEstimate: isOriginal,
              showPercent: true,
              percentLabel: article.isDone
                  ? S.current.filterDone
                  : (isOriginal
                      ? S.current.historyPercentEstimate(percent)
                      : S.current.historyPercent(percent)),
            ),
            const SizedBox(height: AppSpace.s2),
            Text(
              S.current.articleOpenedLine(
                GaplaiFormat.ago(article.lastReadAt, now),
                GaplaiFormat.dateShort(article.firstOpenedAt),
              ),
              style: AppType.caption.copyWith(color: colors.ink2),
            ),
            const SizedBox(height: AppSpace.s5),
            Text(
              S.current.articleSavedHeader(saved.length),
              style: AppType.label.copyWith(color: colors.ink),
            ),
            const SizedBox(height: AppSpace.s2),
            if (saved.isEmpty)
              Text(
                S.current.articleSavedNone,
                style: AppType.bodyS.copyWith(color: colors.ink2),
              )
            else
              Wrap(
                spacing: AppSpace.s2,
                runSpacing: AppSpace.s2,
                children: [
                  // Chạm viên từ để mở chi tiết mục từ.
                  for (final item in saved)
                    AppWordChip(
                      label: item.lemma,
                      onTap: () {
                        Navigator.of(context).pop();
                        _navigator
                            .push(AppRouteInfo.entryDetail(itemId: item.id));
                      },
                    ),
                ],
              ),
            const SizedBox(height: AppSpace.s5),
            // Chuyển bài đã đọc xong về lại "Đang đọc" và ngược lại (YC-10.3).
            AppButton.secondary(
              label: article.isDone
                  ? S.current.articleMarkReading
                  : S.current.articleMarkDone,
              onPressed: _toggleDone,
              isExpanded: true,
            ),
            const SizedBox(height: AppSpace.s3),
            // Xóa ở dòng riêng, chữ đỏ sẫm, nói rõ từ đã lưu không mất.
            Row(
              children: [
                AppButton.delete(
                  label: S.current.articleRemove,
                  onPressed: _remove,
                ),
                const SizedBox(width: AppSpace.s2),
                Expanded(
                  child: Text(
                    S.current.articleRemoveNote,
                    style: AppType.caption.copyWith(color: colors.ink2),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleDone() async {
    final status =
        _article.isDone ? ArticleStatus.reading : ArticleStatus.done;
    await _articles.setStatus(_article.id, status);
    if (status == ArticleStatus.done) {
      await GetIt.instance.get<AnalyticsRepository>().track(
            AnalyticsEvent.articleFinished(
              display: _article.display,
              markedDone: true,
            ),
          );
    }
    final updated = _articles.byId(_article.id);
    if (updated != null && mounted) {
      setState(() => _article = updated);
    }
  }

  /// Xóa ngay, có Hoàn tác (YC-8.5, YC-10.8). Mục đã lưu vẫn giữ.
  Future<void> _remove() async {
    final snapshot = _article;
    final screenReader = context.screenReaderOn;
    Navigator.of(context).pop();
    await _articles.delete(snapshot.id);
    AppFeedback.instance.showUndo(
      S.current.historyRemovedSnack,
      screenReader: screenReader,
      onUndo: () => _articles.restore([snapshot]),
      onExpire: () => _articles.purgeLookups({snapshot.id}),
    );
  }
}
