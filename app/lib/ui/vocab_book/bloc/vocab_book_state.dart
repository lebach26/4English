import 'package:domain/domain.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_state.dart';

part 'vocab_book_state.freezed.dart';

@freezed
class VocabBookState extends BaseBlocState with _$VocabBookState {
  factory VocabBookState({
    @Default(false) bool isLoaded,
    @Default(<SavedItem>[]) List<SavedItem> items,
    @Default(VocabSort.newest) VocabSort sort,
    @Default('') String query,
  }) = _VocabBookState;
}
