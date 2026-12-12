import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_event.dart';

part 'quick_open_event.freezed.dart';

abstract class QuickOpenEvent extends BaseBlocEvent {
  const QuickOpenEvent();
}

@freezed
class QuickOpenPageInitiated extends QuickOpenEvent
    with _$QuickOpenPageInitiated {
  const factory QuickOpenPageInitiated() = _QuickOpenPageInitiated;
}
