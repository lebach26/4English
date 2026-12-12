import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_state.dart';

part 'about_state.freezed.dart';

@freezed
class AboutState extends BaseBlocState with _$AboutState {
  factory AboutState({
    @Default(false) bool isLoading,
  }) = _AboutState;
}
