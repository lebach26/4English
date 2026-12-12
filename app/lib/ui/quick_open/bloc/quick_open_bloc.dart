import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../app.dart';
import 'quick_open_event.dart';
import 'quick_open_state.dart';

@Injectable()
class QuickOpenBloc extends BaseBloc<QuickOpenEvent, QuickOpenState> {
  QuickOpenBloc() : super(QuickOpenState()) {
    on<QuickOpenPageInitiated>(
      _onQuickOpenPageInitiated,
      transformer: log(),
    );
  }

  FutureOr<void> _onQuickOpenPageInitiated(
    QuickOpenPageInitiated event,
    Emitter<QuickOpenState> emit,
  ) async {
    // TODO: xu ly khoi tao man hinh neu can.
  }
}
