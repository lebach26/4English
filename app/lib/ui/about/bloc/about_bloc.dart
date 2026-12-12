import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../app.dart';
import 'about_event.dart';
import 'about_state.dart';

@Injectable()
class AboutBloc extends BaseBloc<AboutEvent, AboutState> {
  AboutBloc() : super(AboutState()) {
    on<AboutPageInitiated>(
      _onAboutPageInitiated,
      transformer: log(),
    );
  }

  FutureOr<void> _onAboutPageInitiated(
    AboutPageInitiated event,
    Emitter<AboutState> emit,
  ) async {
    // TODO: xu ly khoi tao man hinh neu can.
  }
}
