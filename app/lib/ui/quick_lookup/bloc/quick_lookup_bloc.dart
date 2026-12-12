import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../app.dart';
import 'quick_lookup_event.dart';
import 'quick_lookup_state.dart';

@Injectable()
class QuickLookupBloc extends BaseBloc<QuickLookupEvent, QuickLookupState> {
  QuickLookupBloc() : super(QuickLookupState()) {
    on<QuickLookupPageInitiated>(
      _onQuickLookupPageInitiated,
      transformer: log(),
    );
  }

  FutureOr<void> _onQuickLookupPageInitiated(
    QuickLookupPageInitiated event,
    Emitter<QuickLookupState> emit,
  ) async {
    // TODO: xu ly khoi tao man hinh neu can.
  }
}
