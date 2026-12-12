import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_event.dart';

part 'onboarding_share_event.freezed.dart';

abstract class OnboardingShareEvent extends BaseBlocEvent {
  const OnboardingShareEvent();
}

@freezed
class OnboardingSharePageInitiated extends OnboardingShareEvent
    with _$OnboardingSharePageInitiated {
  const factory OnboardingSharePageInitiated() = _OnboardingSharePageInitiated;
}

/// Kết thúc phần Bắt đầu sử dụng: "Bỏ qua" ([openSample] = false) hoặc "Thử
/// với bài mẫu".
class OnboardingFinished extends OnboardingShareEvent {
  const OnboardingFinished({required this.openSample});

  final bool openSample;
}
