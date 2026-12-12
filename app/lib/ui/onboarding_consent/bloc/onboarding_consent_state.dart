import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_state.dart';

part 'onboarding_consent_state.freezed.dart';

@freezed
class OnboardingConsentState extends BaseBlocState with _$OnboardingConsentState {
  factory OnboardingConsentState({
    @Default(false) bool isLoading,
  }) = _OnboardingConsentState;
}
