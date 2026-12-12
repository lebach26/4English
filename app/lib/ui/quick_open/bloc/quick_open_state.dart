import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_state.dart';

part 'quick_open_state.freezed.dart';

@freezed
class QuickOpenState extends BaseBlocState with _$QuickOpenState {
  factory QuickOpenState({
    @Default(false) bool isLoading,
  }) = _QuickOpenState;
}
