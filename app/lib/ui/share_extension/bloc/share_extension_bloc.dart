import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../app.dart';
import 'share_extension_event.dart';
import 'share_extension_state.dart';

@Injectable()
class ShareExtensionBloc extends BaseBloc<ShareExtensionEvent, ShareExtensionState> {
  ShareExtensionBloc() : super(ShareExtensionState()) {
    on<ShareExtensionPageInitiated>(
      _onShareExtensionPageInitiated,
      transformer: log(),
    );
  }

  FutureOr<void> _onShareExtensionPageInitiated(
    ShareExtensionPageInitiated event,
    Emitter<ShareExtensionState> emit,
  ) async {
    // TODO: xu ly khoi tao man hinh neu can.
  }
}
