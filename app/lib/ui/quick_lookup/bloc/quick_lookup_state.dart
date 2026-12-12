import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_state.dart';

part 'quick_lookup_state.freezed.dart';

@freezed
class QuickLookupState extends BaseBlocState with _$QuickLookupState {
  factory QuickLookupState({
    @Default(false) bool isLoading,
  }) = _QuickLookupState;
}
