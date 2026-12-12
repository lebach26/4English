import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_state.dart';

part 'privacy_state.freezed.dart';

@freezed
class PrivacyState extends BaseBlocState with _$PrivacyState {
  factory PrivacyState({
    @Default(false) bool isLoading,
  }) = _PrivacyState;
}
