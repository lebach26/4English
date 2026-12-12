import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_state.dart';

part 'review_done_state.freezed.dart';

@freezed
class ReviewDoneState extends BaseBlocState with _$ReviewDoneState {
  factory ReviewDoneState({
    @Default(false) bool isLoading,
  }) = _ReviewDoneState;
}
