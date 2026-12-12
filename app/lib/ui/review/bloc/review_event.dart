import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_event.dart';

part 'review_event.freezed.dart';

abstract class ReviewEvent extends BaseBlocEvent {
  const ReviewEvent();
}

@freezed
class ReviewPageInitiated extends ReviewEvent with _$ReviewPageInitiated {
  const factory ReviewPageInitiated({@Default('home') String source}) =
      _ReviewPageInitiated;
}

class ReviewCardFlipped extends ReviewEvent {
  const ReviewCardFlipped();
}

class ReviewCardGraded extends ReviewEvent {
  const ReviewCardGraded({required this.remembered});

  final bool remembered;
}
