import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const scheduler = ReviewScheduler();
  final now = DateTime(2026, 10, 15, 21, 30);

  group('ReviewScheduler — YC-5.7', () {
    test('lần ôn đầu tiên là đầu ngày hôm sau ngày lưu', () {
      final state = scheduler.initial(now);

      expect(state.dueAt, DateTime(2026, 10, 16));
      expect(state.step, 0);
      expect(state.isDue(now), isFalse);
      expect(state.isDue(DateTime(2026, 10, 16, 0, 1)), isTrue);
    });

    test('mỗi lần Nhớ, khoảng cách theo thang 3, 7, 14, 30 rồi nhân đôi', () {
      var state = scheduler.initial(now);
      final intervals = <int>[];
      for (var i = 0; i < 7; i++) {
        state = scheduler.remembered(state, now);
        intervals.add(state.lastIntervalDays);
      }

      expect(intervals, [3, 7, 14, 30, 60, 120, 240]);
      expect(state.rememberedCount, 7);
      expect(state.streak, 7);
    });

    test('Chưa nhớ đưa khoảng cách về 1 ngày và về đầu thang', () {
      var state = scheduler.initial(now);
      state = scheduler.remembered(state, now);
      state = scheduler.remembered(state, now);
      state = scheduler.forgot(state, now);

      expect(state.step, 0);
      expect(state.lastIntervalDays, 1);
      expect(state.dueAt, DateTime(2026, 10, 16));
      expect(state.streak, 0);
      expect(state.forgotCount, 1);
      expect(scheduler.intervalIfRemembered(state), 3);
    });

    test('daysUntilDue đếm theo ngày lịch, 0 khi đã đến hạn', () {
      final state = scheduler.remembered(scheduler.initial(now), now);

      expect(scheduler.daysUntilDue(state, now), 3);
      expect(scheduler.daysUntilDue(state, DateTime(2026, 10, 18, 23)), 0);
    });
  });
}
