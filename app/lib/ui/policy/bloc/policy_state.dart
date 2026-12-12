import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_state.dart';

part 'policy_state.freezed.dart';

@freezed
class PolicyState extends BaseBlocState with _$PolicyState {
  factory PolicyState({
    @Default(false) bool isLoading,
  }) = _PolicyState;
}
