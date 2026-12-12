import 'dart:async';

import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';
import 'package:resources/resources.dart';

import 'app_feedback.dart';

/// Lượt Gặp lại đang mở — sống ngoài vòng đời của màn RV-01 và RV-02.
///
/// Lý do: Hoàn tác phải dùng được cả sau thẻ cuối (YC-5.13), lúc RV-01 đã
/// được thay bằng RV-02. Khi đó Hoàn tác đưa lượt về thẻ vừa chấm và mở lại
/// RV-01 (prototype 0.6, `grade()` + thanh Hoàn tác).
class ReviewFlow {
  ReviewFlow._();

  static final ReviewFlow instance = ReviewFlow._();

  LearningRepository get _learning => GetIt.instance.get<LearningRepository>();
  SettingsRepository get _settings => GetIt.instance.get<SettingsRepository>();
  ArticleRepository get _articles => GetIt.instance.get<ArticleRepository>();
  AppNavigator get _navigator => GetIt.instance.get<AppNavigator>();
  AnalyticsRepository get _analytics =>
      GetIt.instance.get<AnalyticsRepository>();

  ReviewSession? _session;
  String _source = 'home';
  bool _flipped = false;
  bool _isShowingDone = false;

  /// Tăng mỗi khi sang thẻ khác — khóa cho hiệu ứng chuyển thẻ.
  int _cardVersion = 0;

  final _changes = StreamController<void>.broadcast();

  Stream<void> get changes => _changes.stream;
  ReviewSession? get session => _session;
  String get source => _source;
  bool get isFlipped => _flipped;
  int get cardVersion => _cardVersion;
  CardType get cardType => _settings.current.cardType;

  void _notify() => _changes.add(null);

  /// Mở lượt mới, hoặc tiếp tục lượt đang dở (Hoàn tác từ RV-02).
  void start({required String source}) {
    final current = _session;
    if (current != null && !current.isFinished && _isResuming) {
      _isResuming = false;
      _notify();

      return;
    }

    _isResuming = false;
    final settings = _settings.current;
    final now = DateTime.now();
    final summary = HomeSummary.compute(
      settings: settings,
      articles: _articles.articles,
      items: _learning.items,
      reviewLog: _learning.reviewLog,
      now: now,
    );
    _session = ReviewSession.build(
      items: _learning.items,
      now: now,
      isFirstAfterAway: summary.isFirstRoundAfterAway,
    );
    _source = source;
    _flipped = false;
    _cardVersion++;
    _completedTracked = false;
    _notify();

    final session = _session!;
    if (!session.isEmpty) {
      // Màn Gặp lại mở với thẻ đầu tiên của lượt (events.json).
      unawaited(_analytics.track(AnalyticsEvent.reviewStarted(
        cardCount: session.total,
        source: ReviewStartSource.fromWire(source),
        returning: summary.isFirstRoundAfterAway,
      )));
    }
  }

  /// `review_completed` gửi một lần mỗi lượt, kể cả khi Hoàn tác thẻ cuối rồi
  /// chấm lại.
  bool _completedTracked = false;

  bool _isResuming = false;

  void flip() {
    if (_flipped || _session?.current == null) {
      return;
    }
    _flipped = true;
    _notify();
  }

  /// Chấm thẻ hiện tại. Trả về `true` khi đó là thẻ cuối của lượt.
  Future<bool> grade({required bool remembered}) async {
    final session = _session;
    if (session == null) {
      return false;
    }
    final cardType = this.cardType;
    final now = DateTime.now();
    final outcome = session.grade(remembered: remembered, now: now);
    if (outcome == null) {
      return session.isFinished;
    }
    _flipped = false;
    _cardVersion++;
    _notify();

    await _learning.recordGrade(
      itemId: outcome.itemId,
      next: outcome.next,
      remembered: remembered,
      cardType: cardType,
      at: now,
    );
    unawaited(_analytics.track(
      AnalyticsEvent.cardAnswered(cardType: cardType, remembered: remembered),
    ));
    if (session.isFinished && !_completedTracked) {
      _completedTracked = true;
      unawaited(_analytics.track(AnalyticsEvent.reviewCompleted(
        reviewed: session.answeredItemIds.length,
        remembered: session.rememberedItemIds.length,
      )));
    }

    // Thanh Hoàn tác trong vài giây (YC-5.13).
    AppFeedback.instance.showUndo(
      remembered
          ? S.current.rvSnackRemembered(outcome.intervalDays)
          : S.current.rvSnackForgot,
      onUndo: undo,
    );

    return session.isFinished;
  }

  /// Hủy hẳn lần chấm gần nhất: lịch về như cũ, thẻ hiện lại ở mặt sau để
  /// chấm lại (YC-5.13).
  Future<void> undo() async {
    final session = _session;
    final outcome = session?.undo();
    if (session == null || outcome == null) {
      return;
    }
    await _learning.undoGrade(
      itemId: outcome.itemId,
      previous: outcome.previous,
    );
    unawaited(_analytics.track(AnalyticsEvent.cardUndone(cardType: cardType)));
    _flipped = true;
    _cardVersion++;
    _notify();

    if (_isShowingDone) {
      _isResuming = true;
      unawaited(_navigator.replace(AppRouteInfo.review(source: _source)));
    }
  }

  Future<void> setCardType(CardType type) async {
    await _settings.update((s) => s.copyWith(cardType: type));
    _notify();
  }

  /// RV-02 đang hiện — để Hoàn tác biết phải mở lại RV-01.
  set isShowingDone(bool value) => _isShowingDone = value;

  /// Thoát giữa lượt: thoát ngay, không hỏi, giữ kết quả (YC-5.15).
  int get answeredCount => _session?.answeredItemIds.length ?? 0;
}
