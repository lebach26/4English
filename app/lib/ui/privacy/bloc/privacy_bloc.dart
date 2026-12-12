import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../app.dart';
import 'privacy_event.dart';
import 'privacy_state.dart';

@Injectable()
class PrivacyBloc extends BaseBloc<PrivacyEvent, PrivacyState> {
  PrivacyBloc() : super(PrivacyState()) {
    on<PrivacyPageInitiated>(
      _onPrivacyPageInitiated,
      transformer: log(),
    );
  }

  FutureOr<void> _onPrivacyPageInitiated(
    PrivacyPageInitiated event,
    Emitter<PrivacyState> emit,
  ) async {
    // TODO: xu ly khoi tao man hinh neu can.
  }
}
