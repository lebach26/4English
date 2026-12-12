import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:rxdart/rxdart.dart';

import '../../../app.dart';
import 'today_event.dart';
import 'today_state.dart';

/// HM-01 · Hôm nay — ghép cài đặt, lịch sử đọc, Sổ từ và trạng thái mạng.
@Injectable()
class TodayBloc extends BaseBloc<TodayEvent, TodayState> {
  TodayBloc(
    this._settings,
    this._articles,
    this._learning,
    this._connectivity,
  ) : super(TodayState()) {
    on<TodayPageInitiated>(_onTodayPageInitiated, transformer: log());
    on<ContinueHiddenChanged>(_onContinueHiddenChanged, transformer: log());
  }

  final SettingsRepository _settings;
  final ArticleRepository _articles;
  final LearningRepository _learning;
  final ConnectivityRepository _connectivity;

  /// Đến hạn tính theo giờ hiện tại — làm mới mỗi phút để khối Gặp lại tự
  /// cập nhật khi qua nửa đêm mà màn vẫn mở.
  static const Duration _tick = Duration(minutes: 1);

  Future<void> _onTodayPageInitiated(
    TodayPageInitiated event,
    Emitter<TodayState> emit,
  ) async {
    final online = _connectivity
        .watchOnline()
        .onErrorReturn(true)
        .startWith(true);
    final data = Rx.combineLatest5(
      _settings.watch(),
      _articles.watchArticles(),
      _learning.watchItems(),
      online,
      Stream<void>.periodic(_tick).startWith(null),
      (AppSettings s, List<Article> a, List<SavedItem> i, bool o, void _) =>
          (settings: s, articles: a, items: i, online: o),
    );

    await emit.forEach(
      data,
      onData: (d) => state.copyWith(
        isLoaded: true,
        settings: d.settings,
        items: d.items,
        isOnline: d.online,
        summary: HomeSummary.compute(
          settings: d.settings,
          articles: d.articles,
          items: d.items,
          reviewLog: _learning.reviewLog,
          now: DateTime.now(),
        ),
      ),
    );
  }

  Future<void> _onContinueHiddenChanged(
    ContinueHiddenChanged event,
    Emitter<TodayState> emit,
  ) =>
      _articles.setHiddenFromContinue(event.articleId, hidden: event.hidden);
}
