import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:rxdart/rxdart.dart';

import '../../../app.dart';
import 'reader_event.dart';
import 'reader_state.dart';

/// RD-01 · Đọc, chế độ đọc.
@Injectable()
class ReaderBloc extends BaseBloc<ReaderEvent, ReaderState> {
  ReaderBloc(this._articles, this._learning, this._settings, this._analytics)
      : super(ReaderState()) {
    on<ReaderPageInitiated>(_onReaderPageInitiated, transformer: log());
    on<ReadingProgressChanged>(_onProgress);
    on<CoachMarkDismissed>(_onCoachMarkDismissed, transformer: log());
    on<ArticleMarkedDone>(_onMarkedDone, transformer: log());
    on<ReaderResumeMarked>(_onResumeMarked, transformer: log());
  }

  final ArticleRepository _articles;
  final LearningRepository _learning;
  final SettingsRepository _settings;
  final AnalyticsRepository _analytics;
  String? _articleId;

  Future<void> _onReaderPageInitiated(
    ReaderPageInitiated event,
    Emitter<ReaderState> emit,
  ) async {
    _articleId = event.articleId;
    final existing = _articles.byId(event.articleId);
    if (existing != null) {
      // Mở bài: ghi lần đọc gần nhất (YC-10.1), đưa bài về thẻ Đọc tiếp.
      final opened =
          await _articles.open(existing.copyWith(lastReadAt: DateTime.now()));
      _trackOpened(opened, OpenMethod.fromWire(event.via));
    }

    final data = Rx.combineLatest3(
      _articles
          .watchArticles()
          .map((list) => list.where((a) => a.id == event.articleId).firstOrNull),
      _learning.watchItems(),
      _settings.watch(),
      (Article? a, List<SavedItem> i, AppSettings s) =>
          (article: a, items: i, settings: s),
    );

    await emit.forEach(
      data,
      onData: (d) => state.copyWith(
        isLoaded: true,
        isMissing: d.article == null,
        // Giữ bản bài đang hiện khi bài bị xóa ở màn khác, để không trắng màn.
        article: d.article ?? state.article,
        items: d.items,
        display: d.settings.display,
        coachMarkSeen: d.settings.coachMarkSeen,
      ),
    );
  }

  /// `article_opened` khi nội dung bài đã hiện (events.json). Lần mở đầu:
  /// bài vào ứng dụng bằng cách nào; lần sau: người dùng chạm ở đâu.
  void _trackOpened(Article article, OpenMethod? via) {
    if (via == null) {
      return;
    }
    final method = article.openCount <= 1
        ? (OpenMethod.fromWire(article.origin) ?? via)
        : via;
    _analytics.track(AnalyticsEvent.articleOpened(
      method: method,
      display: ArticleDisplay.reader,
      openIndex: article.openCount,
    ));
  }

  Future<void> _onProgress(
    ReadingProgressChanged event,
    Emitter<ReaderState> emit,
  ) async {
    final id = _articleId;
    if (id != null) {
      final becameDone = await _articles.updateProgress(
        id,
        position: event.position,
        farthest: event.farthest,
      );
      if (becameDone) {
        await _analytics.track(AnalyticsEvent.articleFinished(
          display: ArticleDisplay.reader,
          markedDone: false,
        ));
      }
    }
  }

  Future<void> _onCoachMarkDismissed(
    CoachMarkDismissed event,
    Emitter<ReaderState> emit,
  ) =>
      _settings.update((s) => s.copyWith(coachMarkSeen: true));

  Future<void> _onMarkedDone(
    ArticleMarkedDone event,
    Emitter<ReaderState> emit,
  ) async {
    final id = _articleId;
    final article = id == null ? null : _articles.byId(id);
    if (id != null && article != null && !article.isDone) {
      await _articles.setStatus(id, ArticleStatus.done);
      await _analytics.track(AnalyticsEvent.articleFinished(
        display: article.display,
        markedDone: true,
      ));
    }
  }

  Future<void> _onResumeMarked(
    ReaderResumeMarked event,
    Emitter<ReaderState> emit,
  ) {
    final id = _articleId;
    if (event.leaving && id != null) {
      return _settings.update(
        (s) => s.copyWith(resumeArticleId: id, resumeAt: DateTime.now()),
      );
    }

    return _settings.update((s) => s.copyWith(clearResume: true));
  }
}
