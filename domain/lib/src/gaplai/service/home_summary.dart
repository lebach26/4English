import '../entity/gaplai_entities.dart';
import 'review_session.dart';

/// Những gì màn Hôm nay hiện — requirements YC-8.1, 8.9, 8.10, 5.9, 5.14.
class HomeSummary {
  const HomeSummary({
    required this.continueArticle,
    required this.reviewQueue,
    required this.isNewUser,
    required this.isReturningAfterAway,
    required this.isFirstRoundAfterAway,
    required this.reviewedToday,
  });

  /// Tính từ dữ liệu hiện có.
  factory HomeSummary.compute({
    required AppSettings settings,
    required List<Article> articles,
    required List<SavedItem> items,
    required List<ReviewLogEntry> reviewLog,
    required DateTime now,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final activeLog = reviewLog.where((e) => !e.undone);
    final openedAt = settings.lastOpenedAt;
    final returning = settings.isReturningAfterAway;
    // Lượt đầu sau khi vắng: chưa chấm thẻ nào kể từ lần mở này (YC-5.9).
    final firstRoundAfterAway = returning &&
        (openedAt == null || !activeLog.any((e) => !e.at.isBefore(openedAt)));

    return HomeSummary(
      continueArticle: continueCandidate(articles, now),
      reviewQueue: ReviewSession.buildQueue(
        items: items,
        now: now,
        isFirstAfterAway: firstRoundAfterAway,
      ),
      isNewUser: items.isEmpty && activeLog.isEmpty,
      isReturningAfterAway: returning,
      isFirstRoundAfterAway: firstRoundAfterAway,
      reviewedToday: activeLog.any((e) => !e.at.isBefore(today)),
    );
  }

  /// Thẻ Đọc tiếp (YC-8.9): đúng một bài "Đang đọc", đọc gần nhất, trong vòng
  /// 7 ngày, chưa bị bỏ khỏi thẻ.
  static Article? continueCandidate(List<Article> articles, DateTime now) {
    Article? best;
    for (final a in articles) {
      final eligible = a.status == ArticleStatus.reading &&
          !a.hiddenFromContinue &&
          now.difference(a.lastReadAt) <= continueWindow;
      if (eligible && (best == null || a.lastReadAt.isAfter(best.lastReadAt))) {
        best = a;
      }
    }

    return best;
  }

  static const Duration continueWindow = Duration(days: 7);

  final Article? continueArticle;

  /// Các mục của lượt Gặp lại sắp mở; số trên khối là độ dài danh sách này
  /// (YC-5.14), không phải tổng tồn.
  final List<SavedItem> reviewQueue;

  /// Chưa lưu từ nào và chưa ôn lần nào — Hôm nay của người mới.
  final bool isNewUser;

  /// Dòng ngày kèm "Chào bạn quay lại" (YC-8.10).
  final bool isReturningAfterAway;
  final bool isFirstRoundAfterAway;

  /// Đã chấm ít nhất một thẻ hôm nay — chọn câu "Hôm nay đã gặp lại hết".
  final bool reviewedToday;

  bool get hasReview => reviewQueue.isNotEmpty;
}
