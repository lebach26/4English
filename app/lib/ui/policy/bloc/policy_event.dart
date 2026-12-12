import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_event.dart';

part 'policy_event.freezed.dart';

abstract class PolicyEvent extends BaseBlocEvent {
  const PolicyEvent();
}

@freezed
class PolicyPageInitiated extends PolicyEvent with _$PolicyPageInitiated {
  const factory PolicyPageInitiated() = _PolicyPageInitiated;
}
