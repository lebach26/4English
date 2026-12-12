import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

SavedItem _item(
  String lemma, {
  required DateTime dueAt,
  int step = 0,
  DateTime? createdAt,
}) {
  return SavedItem(
    id: 'id-$lemma',
    lemma: lemma,
    createdAt: createdAt ?? DateTime(2026, 10, 1),
    sentences: const [],
    review: ReviewSchedule(dueAt: dueAt, step: step, lastIntervalDays: 1),
  );
}

void main() {
  final now = DateTime(2026, 10, 15, 9);
  final yesterday = DateTime(2026, 10, 14);
  final lastWeek = DateTime(2026, 10, 8);
  final tomorrow = DateTime(2026, 10, 16);

  group('ReviewSession.buildQueue — YC-5.2, 5.8, 5.9', () {
    test('chỉ lấy mục đến hạn, quá hạn lâu nhất trước, bậc cao nhất cuối', () {
      final items = [
        _item('a', dueAt: yesterday, step: 1),
        _item('b', dueAt: lastWeek),
        _item('c', dueAt: yesterday, step: 4),
        _item('d', dueAt: tomorrow),
      ];

      final queue = ReviewSession.buildQueue(items: items, now: now);

      expect(queue.map((e) => e.lemma), ['b', 'a', 'c']);
    });

    test('tối đa 20 thẻ; lượt đầu sau khi vắng tối đa 10', () {
      final items = [
        for (var i = 0; i < 30; i++) _item('w$i', dueAt: yesterday),
      ];

      expect(ReviewSession.buildQueue(items: items, now: now), hasLength(20));
      expect(
        ReviewSession.buildQueue(
          items: items,
          now: now,
          isFirstAfterAway: true,
        ),
        hasLength(10),
      );
    });
  });

  group('ReviewSession.grade — YC-5.7, 5.13, 5.14', () {
    test('Nhớ giảm số còn lại; Chưa nhớ đưa thẻ quay lại trước thẻ cuối', () {
      final session = ReviewSession.build(
        items: [
          _item('a', dueAt: lastWeek),
          _item('b', dueAt: yesterday),
          _item('easy', dueAt: yesterday, step: 3),
        ],
        now: now,
      );

      expect(session.remaining, 3);
      expect(session.currentItem!.lemma, 'a');

      final first = session.grade(remembered: false, now: now)!;
      expect(first.remembered, isFalse);
      expect(first.next.lastIntervalDays, 1);
      // Thẻ "a" quay lại nên số còn lại không giảm.
      expect(session.remaining, 3);

      session.grade(remembered: true, now: now); // b
      expect(session.current!.itemId, 'id-a');
      expect(session.current!.isAgain, isTrue);

      session.grade(remembered: true, now: now); // a lần 2
      expect(session.currentItem!.lemma, 'easy');
      session.grade(remembered: true, now: now);

      expect(session.isFinished, isTrue);
      // "Nhớ" tính theo lần chấm đầu.
      expect(session.rememberedItemIds, ['id-b', 'id-easy']);
      expect(session.forgotItemIds, ['id-a']);
    });

    test('Hoàn tác hủy hẳn lần chấm và đưa thẻ về để chấm lại', () {
      final session = ReviewSession.build(
        items: [
          _item('a', dueAt: lastWeek),
          _item('b', dueAt: yesterday),
        ],
        now: now,
      );

      final graded = session.grade(remembered: false, now: now)!;
      expect(session.remaining, 2);

      final undone = session.undo()!;
      expect(undone.itemId, graded.itemId);
      expect(undone.previous.dueAt, lastWeek);
      expect(session.currentItem!.lemma, 'a');
      expect(session.currentItem!.review.dueAt, lastWeek);
      expect(session.remaining, 2);
      expect(session.answeredItemIds, isEmpty);
      expect(session.canUndo, isFalse);
    });

    test('lượt rỗng khi không có mục đến hạn (YC-5.10)', () {
      final session = ReviewSession.build(
        items: [_item('a', dueAt: tomorrow)],
        now: now,
      );

      expect(session.isEmpty, isTrue);
      expect(session.isFinished, isTrue);
      expect(session.grade(remembered: true, now: now), isNull);
    });
  });
}
