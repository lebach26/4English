import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_event.dart';

part 'onboarding_consent_event.freezed.dart';

abstract class OnboardingConsentEvent extends BaseBlocEvent {
  const OnboardingConsentEvent();
}

@freezed
class OnboardingConsentPageInitiated extends OnboardingConsentEvent
    with _$OnboardingConsentPageInitiated {
  const factory OnboardingConsentPageInitiated() = _OnboardingConsentPageInitiated;
}

/// Người dùng bấm "Đồng ý" ([granted] = true) hoặc "Không đồng ý".
class ConsentChosen extends OnboardingConsentEvent {
  const ConsentChosen({required this.granted});

  final bool granted;
}
