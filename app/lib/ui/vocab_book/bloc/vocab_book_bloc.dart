import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:rxdart/rxdart.dart';

import '../../../app.dart';
import 'vocab_book_event.dart';
import 'vocab_book_state.dart';

/// VB-01 · Sổ từ.
@Injectable()
class VocabBookBloc extends BaseBloc<VocabBookEvent, VocabBookState> {
  VocabBookBloc(this._learning, this._settings) : super(VocabBookState()) {
    on<VocabBookPageInitiated>(_onInitiated, transformer: log());
    on<VocabQueryChanged>(_onQueryChanged);
    on<VocabSortChanged>(_onSortChanged, transformer: log());
  }

  final LearningRepository _learning;
  final SettingsRepository _settings;

  Future<void> _onInitiated(
    VocabBookPageInitiated event,
    Emitter<VocabBookState> emit,
  ) async {
    await emit.forEach(
      Rx.combineLatest2(
        _learning.watchItems(),
        _settings.watch().map((s) => s.vocabSort).distinct(),
        (List<SavedItem> items, VocabSort sort) => (items: items, sort: sort),
      ),
      onData: (d) =>
          state.copyWith(isLoaded: true, items: d.items, sort: d.sort),
    );
  }

  void _onQueryChanged(VocabQueryChanged event, Emitter<VocabBookState> emit) =>
      emit(state.copyWith(query: event.query));

  Future<void> _onSortChanged(
    VocabSortChanged event,
    Emitter<VocabBookState> emit,
  ) =>
      _settings.update((s) => s.copyWith(vocabSort: event.sort));
}
