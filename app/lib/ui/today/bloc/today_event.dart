import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_event.dart';

part 'today_event.freezed.dart';

abstract class TodayEvent extends BaseBlocEvent {
  const TodayEvent();
}

@freezed
class TodayPageInitiated extends TodayEvent with _$TodayPageInitiated {
  const factory TodayPageInitiated() = _TodayPageInitiated;
}

/// "Không đọc tiếp bài này" ([hidden] = true) hoặc Hoàn tác của nó (YC-8.9).
class ContinueHiddenChanged extends TodayEvent {
  const ContinueHiddenChanged({required this.articleId, required this.hidden});

  final String articleId;
  final bool hidden;
}
