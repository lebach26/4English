import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../app.dart';
import 'review_done_event.dart';
import 'review_done_state.dart';

@Injectable()
class ReviewDoneBloc extends BaseBloc<ReviewDoneEvent, ReviewDoneState> {
  ReviewDoneBloc() : super(ReviewDoneState()) {
    on<ReviewDonePageInitiated>(
      _onReviewDonePageInitiated,
      transformer: log(),
    );
  }

  FutureOr<void> _onReviewDonePageInitiated(
    ReviewDonePageInitiated event,
    Emitter<ReviewDoneState> emit,
  ) async {
    // TODO: xu ly khoi tao man hinh neu can.
  }
}
