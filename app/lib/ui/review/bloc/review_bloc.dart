import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../app.dart';
import 'review_event.dart';
import 'review_state.dart';

/// RV-01 · Gặp lại — lượt nằm ở [ReviewFlow] để Hoàn tác dùng được cả sau
/// thẻ cuối (YC-5.13).
@Injectable()
class ReviewBloc extends BaseBloc<ReviewEvent, ReviewState> {
  ReviewBloc() : super(ReviewState()) {
    on<ReviewPageInitiated>(_onReviewPageInitiated, transformer: log());
    on<ReviewCardFlipped>(_onFlipped);
    on<ReviewCardGraded>(_onGraded, transformer: log());
  }

  final ReviewFlow _flow = ReviewFlow.instance;

  Future<void> _onReviewPageInitiated(
    ReviewPageInitiated event,
    Emitter<ReviewState> emit,
  ) async {
    final stream = _flow.changes;
    _flow.start(source: event.source);
    emit(state.copyWith(isLoaded: true, revision: state.revision + 1));
    await emit.forEach<void>(
      stream,
      onData: (_) => state.copyWith(revision: state.revision + 1),
    );
  }

  void _onFlipped(ReviewCardFlipped event, Emitter<ReviewState> emit) =>
      _flow.flip();

  Future<void> _onGraded(
    ReviewCardGraded event,
    Emitter<ReviewState> emit,
  ) async {
    final finished = await _flow.grade(remembered: event.remembered);
    if (finished) {
      // Chấm thẻ cuối: thay RV-01 bằng RV-02, mờ dần.
      unawaited(navigator.replace(const AppRouteInfo.reviewDone()));
    }
  }
}
