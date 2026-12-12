import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_event.dart';

part 'entry_detail_event.freezed.dart';

abstract class EntryDetailEvent extends BaseBlocEvent {
  const EntryDetailEvent();
}

@freezed
class EntryDetailPageInitiated extends EntryDetailEvent
    with _$EntryDetailPageInitiated {
  const factory EntryDetailPageInitiated({required String itemId}) =
      _EntryDetailPageInitiated;
}
