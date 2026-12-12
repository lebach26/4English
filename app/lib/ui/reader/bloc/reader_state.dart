import 'package:domain/domain.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_state.dart';

part 'reader_state.freezed.dart';

@freezed
class ReaderState extends BaseBlocState with _$ReaderState {
  factory ReaderState({
    @Default(false) bool isLoaded,

    /// Bài không còn trong lịch sử (đã bị xóa ở màn khác).
    @Default(false) bool isMissing,
    Article? article,
    @Default(<SavedItem>[]) List<SavedItem> items,
    @Default(ReaderDisplay()) ReaderDisplay display,
    @Default(true) bool coachMarkSeen,
  }) = _ReaderState;
}
