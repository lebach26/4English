import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_state.dart';

part 'share_extension_state.freezed.dart';

@freezed
class ShareExtensionState extends BaseBlocState with _$ShareExtensionState {
  factory ShareExtensionState({
    @Default(false) bool isLoading,
  }) = _ShareExtensionState;
}
