import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../app.dart';
import 'entry_detail_event.dart';
import 'entry_detail_state.dart';

/// VB-02 · Chi tiết mục từ — theo dõi mục trong Sổ từ.
@Injectable()
class EntryDetailBloc extends BaseBloc<EntryDetailEvent, EntryDetailState> {
  EntryDetailBloc(this._learning) : super(EntryDetailState()) {
    on<EntryDetailPageInitiated>(_onInitiated, transformer: log());
  }

  final LearningRepository _learning;

  Future<void> _onInitiated(
    EntryDetailPageInitiated event,
    Emitter<EntryDetailState> emit,
  ) async {
    await emit.forEach(
      _learning.watchItems(),
      onData: (items) => state.copyWith(
        isLoaded: true,
        item: items.where((i) => i.id == event.itemId).firstOrNull,
      ),
    );
  }
}
