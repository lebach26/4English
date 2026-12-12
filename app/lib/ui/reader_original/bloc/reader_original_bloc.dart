import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../app.dart';
import 'reader_original_event.dart';
import 'reader_original_state.dart';

@Injectable()
class ReaderOriginalBloc extends BaseBloc<ReaderOriginalEvent, ReaderOriginalState> {
  ReaderOriginalBloc() : super(ReaderOriginalState()) {
    on<ReaderOriginalPageInitiated>(
      _onReaderOriginalPageInitiated,
      transformer: log(),
    );
  }

  FutureOr<void> _onReaderOriginalPageInitiated(
    ReaderOriginalPageInitiated event,
    Emitter<ReaderOriginalState> emit,
  ) async {
    // TODO: xu ly khoi tao man hinh neu can.
  }
}
