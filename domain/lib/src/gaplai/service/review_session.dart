import '../entity/gaplai_entities.dart';
import 'review_scheduler.dart';

/// Một thẻ trong lượt Gặp lại.
class SessionCard {
  const SessionCard({required this.itemId, this.isAgain = false});

  final String itemId;

  /// Thẻ quay lại vì "Chưa nhớ" — mặt trước ghi "Gặp lại trong lượt ·".
  final bool isAgain;
}

/// Kết quả một lần chấm, để tầng data ghi lại.
class GradeOutcome {
  const GradeOutcome({
    required this.itemId,
    required this.previous,
    required this.next,
    required this.remembered,
    required this.intervalDays,
  });

  final String itemId;
  final ReviewSchedule previous;
  final ReviewSchedule next;
  final bool remembered;

  /// Khoảng cách tới lần gặp lại kế tiếp (ngày), cho thanh Hoàn tác.
  final int intervalDays;
}

class _Snapshot {
  const _Snapshot({
    required this.queue,
    required this.index,
    required this.firstAnswers,
    required this.outcome,
  });

  final List<SessionCard> queue;
  final int index;
  final Map<String, bool> firstAnswers;
  final GradeOutcome outcome;
}

/// Lượt Gặp lại — requirements YC-5.2, 5.5, 5.7, 5.8, 5.9, 5.12–5.14.
///
/// Hành vi theo prototype 0.6 (`buildQueue`, `grade`, nút Hoàn tác):
/// - Tối đa 20 thẻ, 10 thẻ cho lượt đầu sau khi vắng từ 3 ngày.
/// - Mục quá hạn lâu nhất trước; khi có từ 2 thẻ, mục ở bậc cao nhất đứng cuối.
/// - "Chưa nhớ": mục quay lại trong lượt, đặt trước thẻ cuối "dễ nhất".
/// - Hoàn tác hủy hẳn lần chấm và đưa thẻ về để chấm lại.
class ReviewSession {
  ReviewSession._(this._queue, this._items, this._scheduler)
      : _easiestId = _queue.length >= 2 ? _queue.last.itemId : null;

  /// Dựng lượt từ các mục đã lưu.
  factory ReviewSession.build({
    required List<SavedItem> items,
    required DateTime now,
    bool isFirstAfterAway = false,
    ReviewScheduler scheduler = const ReviewScheduler(),
  }) {
    final cards = buildQueue(
      items: items,
      now: now,
      isFirstAfterAway: isFirstAfterAway,
    );

    return ReviewSession._(
      cards.map((item) => SessionCard(itemId: item.id)).toList(),
      {for (final item in items) item.id: item},
      scheduler,
    );
  }

  static const int maxCards = 20;
  static const int maxCardsAfterAway = 10;

  /// Các mục của lượt sắp mở, đúng thứ tự — dùng cả cho số trên khối Gặp lại
  /// ở Hôm nay (YC-5.14: số thẻ của lượt, không phải tổng tồn).
  static List<SavedItem> buildQueue({
    required List<SavedItem> items,
    required DateTime now,
    bool isFirstAfterAway = false,
  }) {
    final cap = isFirstAfterAway ? maxCardsAfterAway : maxCards;
    final due = items.where((item) => item.review.isDue(now)).toList()
      ..sort((a, b) {
        final byDue = a.review.dueAt.compareTo(b.review.dueAt);

        return byDue != 0 ? byDue : a.createdAt.compareTo(b.createdAt);
      });
    final queue = due.take(cap).toList();

    if (queue.length >= 2) {
      // Khi nhiều mục cùng bậc cao nhất, chọn mục ít quá hạn nhất (đứng sau
      // cùng) để không đẩy mục quá hạn lâu nhất xuống cuối lượt.
      var strongest = 0;
      for (var i = 1; i < queue.length; i++) {
        if (queue[i].review.step >= queue[strongest].review.step) {
          strongest = i;
        }
      }
      queue.add(queue.removeAt(strongest));
    }

    return queue;
  }

  final List<SessionCard> _queue;
  final Map<String, SavedItem> _items;
  final ReviewScheduler _scheduler;
  final List<_Snapshot> _history = [];

  /// Lần chấm đầu của mỗi mục: "nhớ" là lần chấm đầu là Nhớ (YC-9, #88).
  final Map<String, bool> _firstAnswers = {};
  int _index = 0;

  /// Mục ở thẻ cuối lúc dựng lượt — thẻ quay lại được chèn trước nó.
  final String? _easiestId;

  bool get isEmpty => _queue.isEmpty;
  bool get isFinished => _index >= _queue.length;

  /// Số thẻ còn lại, tính cả thẻ quay lại do "Chưa nhớ" (YC-5.14).
  int get remaining => _queue.length - _index;

  /// Số thẻ đã đi qua (để vẽ vạch tiến độ của lượt).
  int get done => _index;
  int get total => _queue.length;

  SessionCard? get current => isFinished ? null : _queue[_index];

  SavedItem? itemOf(String itemId) => _items[itemId];

  SavedItem? get currentItem {
    final card = current;

    return card == null ? null : _items[card.itemId];
  }

  bool get canUndo => _history.isNotEmpty;

  /// Các mục đã chấm, theo thứ tự chấm lần đầu.
  List<String> get answeredItemIds => _firstAnswers.keys.toList();

  /// Các mục mà lần chấm đầu là "Nhớ".
  List<String> get rememberedItemIds =>
      _firstAnswers.entries.where((e) => e.value).map((e) => e.key).toList();

  List<String> get forgotItemIds =>
      _firstAnswers.entries.where((e) => !e.value).map((e) => e.key).toList();

  /// Khoảng cách nếu chấm Nhớ thẻ hiện tại.
  int get currentRememberInterval {
    final item = currentItem;

    return item == null ? 1 : _scheduler.intervalIfRemembered(item.review);
  }

  /// Chấm thẻ hiện tại. Trả về kết quả để lưu; `null` nếu lượt đã xong.
  GradeOutcome? grade({required bool remembered, required DateTime now}) {
    final card = current;
    final item = currentItem;
    if (card == null || item == null) {
      return null;
    }

    final previous = item.review;
    final next = remembered
        ? _scheduler.remembered(previous, now)
        : _scheduler.forgot(previous, now);
    final outcome = GradeOutcome(
      itemId: item.id,
      previous: previous,
      next: next,
      remembered: remembered,
      intervalDays: next.lastIntervalDays,
    );

    _history.add(_Snapshot(
      queue: List.of(_queue),
      index: _index,
      firstAnswers: Map.of(_firstAnswers),
      outcome: outcome,
    ));

    _firstAnswers.putIfAbsent(item.id, () => remembered);
    _items[item.id] = item.copyWith(review: next);

    if (!remembered) {
      final again = SessionCard(itemId: item.id, isAgain: true);
      final lastIndex = _queue.length - 1;
      final lastIsEasiest = lastIndex > _index &&
          _queue[lastIndex].itemId == _easiestId &&
          !_queue[lastIndex].isAgain;
      if (lastIsEasiest) {
        _queue.insert(lastIndex, again);
      } else {
        _queue.add(again);
      }
    }

    _index++;

    return outcome;
  }

  /// Hủy lần chấm gần nhất. Trả về lần chấm bị hủy để tầng data khôi phục lịch
  /// ([GradeOutcome.previous]); `null` nếu không có gì để hủy.
  GradeOutcome? undo() {
    if (_history.isEmpty) {
      return null;
    }

    final snapshot = _history.removeLast();
    _queue
      ..clear()
      ..addAll(snapshot.queue);
    _index = snapshot.index;
    _firstAnswers
      ..clear()
      ..addAll(snapshot.firstAnswers);
    final item = _items[snapshot.outcome.itemId];
    if (item != null) {
      _items[item.id] = item.copyWith(review: snapshot.outcome.previous);
    }

    return snapshot.outcome;
  }
}
