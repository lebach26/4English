import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_state.dart';

part 'onboarding_share_state.freezed.dart';

@freezed
class OnboardingShareState extends BaseBlocState with _$OnboardingShareState {
  factory OnboardingShareState({
    @Default(false) bool isLoading,
  }) = _OnboardingShareState;
}
