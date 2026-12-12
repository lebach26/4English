import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../app.dart';
import 'policy_event.dart';
import 'policy_state.dart';

@Injectable()
class PolicyBloc extends BaseBloc<PolicyEvent, PolicyState> {
  PolicyBloc() : super(PolicyState()) {
    on<PolicyPageInitiated>(
      _onPolicyPageInitiated,
      transformer: log(),
    );
  }

  FutureOr<void> _onPolicyPageInitiated(
    PolicyPageInitiated event,
    Emitter<PolicyState> emit,
  ) async {
    // TODO: xu ly khoi tao man hinh neu can.
  }
}
