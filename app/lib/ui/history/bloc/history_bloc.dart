import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:rxdart/rxdart.dart';

import '../../../app.dart';
import 'history_event.dart';
import 'history_state.dart';

/// HS-01 · Lịch sử.
@Injectable()
class HistoryBloc extends BaseBloc<HistoryEvent, HistoryState> {
  HistoryBloc(this._articles, this._learning) : super(HistoryState()) {
    on<HistoryPageInitiated>(_onInitiated, transformer: log());
    on<HistoryFilterChanged>(
      (e, emit) => emit(state.copyWith(filter: e.filter)),
    );
    on<HistoryQueryChanged>((e, emit) => emit(state.copyWith(query: e.query)));
    on<HistorySearchToggled>(
      (e, emit) => emit(state.copyWith(
        isSearching: !state.isSearching,
        query: state.isSearching ? '' : state.query,
      )),
    );
  }

  final ArticleRepository _articles;
  final LearningRepository _learning;

  Future<void> _onInitiated(
    HistoryPageInitiated event,
    Emitter<HistoryState> emit,
  ) async {
    await emit.forEach(
      Rx.combineLatest2(
        _articles.watchArticles(),
        _learning.watchItems(),
        (List<Article> articles, List<SavedItem> items) =>
            (articles: articles, items: items),
      ),
      onData: (d) {
        final counts = <String, int>{};
        for (final item in d.items) {
          final ids = {
            for (final s in item.sentences)
              if (s.articleId != null) s.articleId!,
          };
          for (final id in ids) {
            counts[id] = (counts[id] ?? 0) + 1;
          }
        }

        return state.copyWith(
          isLoaded: true,
          articles: d.articles,
          savedCounts: counts,
        );
      },
    );
  }
}
