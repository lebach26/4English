import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 10, 15, 9);

  SavedItem item(String lemma, DateTime due) => SavedItem(
        id: lemma,
        lemma: lemma,
        createdAt: DateTime(2026, 10, 1),
        sentences: const [],
        review: ReviewSchedule(dueAt: due),
      );

  Article article(String id, DateTime lastRead, {bool hidden = false}) =>
      Article(
        id: id,
        url: 'https://$id',
        title: id,
        domain: id,
        firstOpenedAt: lastRead,
        lastReadAt: lastRead,
        hiddenFromContinue: hidden,
      );

  test('người mới: chưa có mục, chưa ôn (HM-01 người mới)', () {
    final summary = HomeSummary.compute(
      settings: const AppSettings(installId: 'x'),
      articles: [SampleArticle.create(now)],
      items: const [],
      reviewLog: const [],
      now: now,
    );

    expect(summary.isNewUser, isTrue);
    expect(summary.hasReview, isFalse);
    expect(summary.continueArticle!.id, SampleArticle.id);
    expect(summary.isReturningAfterAway, isFalse);
  });

  test('vắng từ 3 ngày: lời chào và lượt đầu tối đa 10 thẻ (YC-5.9, 8.10)',
      () {
    final items = [
      for (var i = 0; i < 15; i++) item('w$i', DateTime(2026, 10, 10)),
    ];
    final settings = AppSettings(
      installId: 'x',
      previousOpenedAt: now.subtract(const Duration(days: 5)),
      lastOpenedAt: now,
    );

    final first = HomeSummary.compute(
      settings: settings,
      articles: const [],
      items: items,
      reviewLog: const [],
      now: now,
    );
    expect(first.isReturningAfterAway, isTrue);
    expect(first.reviewQueue, hasLength(10));

    // Đã chấm một thẻ sau lần mở này: các lượt sau theo giới hạn thường.
    final later = HomeSummary.compute(
      settings: settings,
      articles: const [],
      items: items,
      reviewLog: [
        ReviewLogEntry(
          id: 'l',
          itemId: 'w0',
          cardType: CardType.bySentence,
          remembered: true,
          at: now.add(const Duration(minutes: 5)),
        ),
      ],
      now: now.add(const Duration(minutes: 10)),
    );
    expect(later.reviewQueue, hasLength(15));
    expect(later.reviewedToday, isTrue);
  });

  test('thẻ Đọc tiếp bỏ qua bài đã ẩn và bài quá 7 ngày (YC-8.9)', () {
    final candidate = HomeSummary.continueCandidate(
      [
        article('old', now.subtract(const Duration(days: 8))),
        article('hidden', now.subtract(const Duration(hours: 1)), hidden: true),
        article('ok', now.subtract(const Duration(days: 2))),
      ],
      now,
    );

    expect(candidate!.id, 'ok');
  });
}
