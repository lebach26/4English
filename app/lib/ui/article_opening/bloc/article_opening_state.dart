import 'package:domain/domain.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_state.dart';

part 'article_opening_state.freezed.dart';

/// Bước đang làm ở EN-01.
enum OpeningPhase {
  /// Tải trang và tách nội dung để mở ở chế độ đọc (YC-1.5).
  reader,

  /// Không tách được: tải trang gốc trong WebView (YC-1.6).
  original,
}

@freezed
class ArticleOpeningState extends BaseBlocState with _$ArticleOpeningState {
  factory ArticleOpeningState({
    @Default(OpeningPhase.reader) OpeningPhase phase,

    /// Bài đã có trong lịch sử, đang tải lại phần chữ (YC-10.6).
    @Default(false) bool isReopen,

    /// Quá 8 giây chưa xong (EN-01 · quá 8 giây).
    @Default(false) bool isSlow,

    /// Không mở được trang: mất mạng, trang không phản hồi, hay kết nối không
    /// an toàn. `null` khi chưa có lỗi.
    OpenFailure? failure,

    /// Link trỏ tới nội dung không phải trang web (YC-1.7): "PDF", "video"…
    String? unsupportedKind,
  }) = _ArticleOpeningState;
}
