import 'package:domain/domain.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_state.dart';

part 'history_state.freezed.dart';

@freezed
class HistoryState extends BaseBlocState with _$HistoryState {
  factory HistoryState({
    @Default(false) bool isLoaded,
    @Default(<Article>[]) List<Article> articles,

    /// Số mục đã lưu từ mỗi bài (YC-10.1), theo id bài.
    @Default(<String, int>{}) Map<String, int> savedCounts,

    /// `null` = Tất cả (mặc định, YC-10.5).
    ArticleStatus? filter,
    @Default('') String query,
    @Default(false) bool isSearching,
  }) = _HistoryState;
}
