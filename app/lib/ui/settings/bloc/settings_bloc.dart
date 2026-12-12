import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../app.dart';
import 'settings_event.dart';
import 'settings_state.dart';

@Injectable()
class SettingsBloc extends BaseBloc<SettingsEvent, SettingsState> {
  SettingsBloc() : super(SettingsState()) {
    on<SettingsPageInitiated>(
      _onSettingsPageInitiated,
      transformer: log(),
    );
  }

  FutureOr<void> _onSettingsPageInitiated(
    SettingsPageInitiated event,
    Emitter<SettingsState> emit,
  ) async {
    // TODO: xu ly khoi tao man hinh neu can.
  }
}
