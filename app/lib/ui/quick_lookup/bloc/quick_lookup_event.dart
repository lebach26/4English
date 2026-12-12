import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_event.dart';

part 'quick_lookup_event.freezed.dart';

abstract class QuickLookupEvent extends BaseBlocEvent {
  const QuickLookupEvent();
}

@freezed
class QuickLookupPageInitiated extends QuickLookupEvent with _$QuickLookupPageInitiated {
  const factory QuickLookupPageInitiated() = _QuickLookupPageInitiated;
}
