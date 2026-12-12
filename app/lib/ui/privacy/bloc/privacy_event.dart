import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_event.dart';

part 'privacy_event.freezed.dart';

abstract class PrivacyEvent extends BaseBlocEvent {
  const PrivacyEvent();
}

@freezed
class PrivacyPageInitiated extends PrivacyEvent with _$PrivacyPageInitiated {
  const factory PrivacyPageInitiated() = _PrivacyPageInitiated;
}
