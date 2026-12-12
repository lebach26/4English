import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_event.dart';

part 'reader_event.freezed.dart';

abstract class ReaderEvent extends BaseBlocEvent {
  const ReaderEvent();
}

@freezed
class ReaderPageInitiated extends ReaderEvent with _$ReaderPageInitiated {
  /// [via]: giá trị `method` của `article_opened`; `null` = không gửi.
  const factory ReaderPageInitiated({
    required String articleId,
    String? via,
  }) = _ReaderPageInitiated;
}

/// Vị trí đọc mới (0–1). [farthest]: vị trí xa nhất trong lần đọc này.
class ReadingProgressChanged extends ReaderEvent {
  const ReadingProgressChanged({required this.position, required this.farthest});

  final double position;
  final double farthest;
}

/// Gợi ý tại chỗ đã được tắt — chỉ hiện một lần (YC-7.4).
class CoachMarkDismissed extends ReaderEvent {
  const CoachMarkDismissed();
}

/// "Đánh dấu đã đọc xong" ở khối Hết bài (bài quá ngắn để cuộn tới 90%).
class ArticleMarkedDone extends ReaderEvent {
  const ArticleMarkedDone();
}

/// Rời màn đọc mà không bấm quay lại (chuyển ứng dụng, khóa máy) — nhớ bài
/// để mở thẳng nếu quay lại trong 30 phút (YC-8.8). [leaving] = false khi
/// người dùng tự thoát bằng nút quay lại: xóa dấu.
class ReaderResumeMarked extends ReaderEvent {
  const ReaderResumeMarked({required this.leaving});

  final bool leaving;
}
