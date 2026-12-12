import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_state.dart';

part 'review_state.freezed.dart';

/// Trạng thái hiển thị của RV-01. Dữ liệu của lượt nằm ở [ReviewFlow]; state
/// chỉ báo cho màn dựng lại khi lượt đổi.
@freezed
class ReviewState extends BaseBlocState with _$ReviewState {
  factory ReviewState({
    @Default(false) bool isLoaded,
    @Default(0) int revision,
  }) = _ReviewState;
}
