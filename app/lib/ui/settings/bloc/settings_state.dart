import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_state.dart';

part 'settings_state.freezed.dart';

@freezed
class SettingsState extends BaseBlocState with _$SettingsState {
  factory SettingsState({
    @Default(false) bool isLoading,
  }) = _SettingsState;
}
