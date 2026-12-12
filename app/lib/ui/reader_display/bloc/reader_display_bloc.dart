import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../app.dart';
import 'reader_display_event.dart';
import 'reader_display_state.dart';

@Injectable()
class ReaderDisplayBloc extends BaseBloc<ReaderDisplayEvent, ReaderDisplayState> {
  ReaderDisplayBloc() : super(ReaderDisplayState()) {
    on<ReaderDisplayPageInitiated>(
      _onReaderDisplayPageInitiated,
      transformer: log(),
    );
  }

  FutureOr<void> _onReaderDisplayPageInitiated(
    ReaderDisplayPageInitiated event,
    Emitter<ReaderDisplayState> emit,
  ) async {
    // TODO: xu ly khoi tao man hinh neu can.
  }
}
