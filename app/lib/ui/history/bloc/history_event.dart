import 'package:domain/domain.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_event.dart';

part 'history_event.freezed.dart';

abstract class HistoryEvent extends BaseBlocEvent {
  const HistoryEvent();
}

@freezed
class HistoryPageInitiated extends HistoryEvent with _$HistoryPageInitiated {
  const factory HistoryPageInitiated() = _HistoryPageInitiated;
}

class HistoryFilterChanged extends HistoryEvent {
  const HistoryFilterChanged(this.filter);

  final ArticleStatus? filter;
}

class HistoryQueryChanged extends HistoryEvent {
  const HistoryQueryChanged(this.query);

  final String query;
}

class HistorySearchToggled extends HistoryEvent {
  const HistorySearchToggled();
}
