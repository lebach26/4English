import 'package:domain/domain.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_state.dart';

part 'today_state.freezed.dart';

@freezed
class TodayState extends BaseBlocState with _$TodayState {
  factory TodayState({
    @Default(false) bool isLoaded,
    HomeSummary? summary,
    @Default(AppSettings(installId: '')) AppSettings settings,

    /// Mục đã lưu theo id — để lấy tên miền nguồn cho khối Gặp lại.
    @Default(<SavedItem>[]) List<SavedItem> items,
    @Default(true) bool isOnline,
  }) = _TodayState;
}
