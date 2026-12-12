import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_state.dart';

part 'reader_display_state.freezed.dart';

@freezed
class ReaderDisplayState extends BaseBlocState with _$ReaderDisplayState {
  factory ReaderDisplayState({
    @Default(false) bool isLoading,
  }) = _ReaderDisplayState;
}
