import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_event.dart';

part 'review_done_event.freezed.dart';

abstract class ReviewDoneEvent extends BaseBlocEvent {
  const ReviewDoneEvent();
}

@freezed
class ReviewDonePageInitiated extends ReviewDoneEvent with _$ReviewDonePageInitiated {
  const factory ReviewDonePageInitiated() = _ReviewDonePageInitiated;
}
