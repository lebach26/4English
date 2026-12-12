import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_event.dart';

part 'reader_original_event.freezed.dart';

abstract class ReaderOriginalEvent extends BaseBlocEvent {
  const ReaderOriginalEvent();
}

@freezed
class ReaderOriginalPageInitiated extends ReaderOriginalEvent with _$ReaderOriginalPageInitiated {
  const factory ReaderOriginalPageInitiated() = _ReaderOriginalPageInitiated;
}
