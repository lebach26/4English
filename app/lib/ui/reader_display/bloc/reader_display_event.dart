import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_event.dart';

part 'reader_display_event.freezed.dart';

abstract class ReaderDisplayEvent extends BaseBlocEvent {
  const ReaderDisplayEvent();
}

@freezed
class ReaderDisplayPageInitiated extends ReaderDisplayEvent with _$ReaderDisplayPageInitiated {
  const factory ReaderDisplayPageInitiated() = _ReaderDisplayPageInitiated;
}
