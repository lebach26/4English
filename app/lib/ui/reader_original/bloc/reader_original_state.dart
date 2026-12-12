import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_state.dart';

part 'reader_original_state.freezed.dart';

@freezed
class ReaderOriginalState extends BaseBlocState with _$ReaderOriginalState {
  factory ReaderOriginalState({
    @Default(false) bool isLoading,
  }) = _ReaderOriginalState;
}
