import 'package:domain/domain.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_state.dart';

part 'entry_detail_state.freezed.dart';

@freezed
class EntryDetailState extends BaseBlocState with _$EntryDetailState {
  factory EntryDetailState({
    @Default(false) bool isLoaded,

    /// `null` khi mục đã bị xóa.
    SavedItem? item,
  }) = _EntryDetailState;
}
