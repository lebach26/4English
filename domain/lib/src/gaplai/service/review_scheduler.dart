import '../entity/gaplai_entities.dart';

/// Lịch Gặp lại theo thang cố định — requirements YC-5.7 (#50).
///
/// - Lần đầu là ngày hôm sau ngày lưu.
/// - Mỗi lần "Nhớ": khoảng cách theo thang 1, 3, 7, 14, 30 ngày; sau 30 ngày
///   mỗi lần "Nhớ" nhân đôi khoảng cách.
/// - "Chưa nhớ": khoảng cách quay về 1 ngày (thẻ còn quay lại trong lượt —
///   việc đó do [ReviewSession] lo).
///
/// [ReviewSchedule.step] là chỉ số trên thang, giống `STEPS` của prototype 0.6:
/// bậc 0 = khoảng 1 ngày.
class ReviewScheduler {
  const ReviewScheduler();

  static const List<int> ladder = [1, 3, 7, 14, 30];

  /// Lịch của một mục vừa lưu: đến hạn đầu ngày mai.
  ReviewSchedule initial(DateTime now) =>
      ReviewSchedule(dueAt: _startOfDay(now).add(const Duration(days: 1)), lastIntervalDays: 1);

  /// Khoảng cách (ngày) nếu chấm "Nhớ" ngay bây giờ — dùng cho dòng
  /// "Gặp lại sau N ngày" dưới nút Nhớ và thanh Hoàn tác.
  int intervalIfRemembered(ReviewSchedule state) {
    final nextStep = state.step + 1;
    if (nextStep < ladder.length) {
      return ladder[nextStep];
    }

    // Quá 30 ngày: nhân đôi khoảng cách đang dùng.
    final base = state.lastIntervalDays < ladder.last
        ? ladder.last
        : state.lastIntervalDays;

    return base * 2;
  }

  ReviewSchedule remembered(ReviewSchedule state, DateTime now) {
    final interval = intervalIfRemembered(state);

    return ReviewSchedule(
      dueAt: _startOfDay(now).add(Duration(days: interval)),
      step: state.step + 1,
      rememberedCount: state.rememberedCount + 1,
      forgotCount: state.forgotCount,
      streak: state.streak + 1,
      lastIntervalDays: interval,
    );
  }

  ReviewSchedule forgot(ReviewSchedule state, DateTime now) {
    return ReviewSchedule(
      dueAt: _startOfDay(now).add(const Duration(days: 1)),
      step: 0,
      rememberedCount: state.rememberedCount,
      forgotCount: state.forgotCount + 1,
      streak: 0,
      lastIntervalDays: 1,
    );
  }

  /// Số ngày từ hôm nay tới lần gặp lại; 0 = đã đến hạn.
  int daysUntilDue(ReviewSchedule state, DateTime now) {
    final today = _startOfDay(now);
    final due = _startOfDay(state.dueAt);
    if (!due.isAfter(today)) {
      return 0;
    }

    return due.difference(today).inHours ~/ 24 +
        (due.difference(today).inHours % 24 >= 12 ? 1 : 0);
  }

  static DateTime _startOfDay(DateTime t) => DateTime(t.year, t.month, t.day);
}
