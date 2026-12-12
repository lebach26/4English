import 'dart:math' as math;

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

import '../../domain.dart';

part 'flashcard_review_use_case.freezed.dart';

/// Xử lý một lần ôn thẻ: cập nhật trạng thái spaced repetition theo thuật toán
/// SM-2 rồi lưu lại từ. Toàn bộ tính toán nằm ở domain để dễ test và không phụ
/// thuộc tầng data.
///
/// Thuật toán SM-2 (SuperMemo 2):
/// - q < 3 (again): coi như sai → repetitions = 0, interval = 1 ngày.
/// - q >= 3: repetitions++. interval:
///     repetitions == 1 → 1 ngày
///     repetitions == 2 → 6 ngày
///     còn lại          → round(interval_cũ * easeFactor)
/// - easeFactor mới = ef + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02)),
///   nhưng không nhỏ hơn 1.3.
@Injectable()
class FlashcardReviewUseCase
    extends BaseFutureUseCase<FlashcardReviewInput, FlashcardReviewOutput> {
  const FlashcardReviewUseCase(this._repository);

  final Repository _repository;

  static const int _minuteMillis = 60 * 1000;
  static const int _dayMillis = 24 * 60 * 60 * 1000;

  @protected
  @override
  Future<FlashcardReviewOutput> buildUseCase(FlashcardReviewInput input) async {
    final updated = _applySm2(input.vocabulary, input.grade, input.nowMillis);
    _repository.putVocabulary(updated);

    return FlashcardReviewOutput(vocabulary: updated);
  }

  Vocabulary _applySm2(Vocabulary v, ReviewGrade grade, int nowMillis) {
    final q = grade.score;

    // Ease factor mới, chặn sàn 1.3.
    final newEase = math.max(
      1.3,
      v.easeFactor + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02)),
    );

    if (q < 3) {
      // Trả lời sai: học lại sau ~10 phút trong phiên, interval về mốc đầu.
      return v.copyWith(
        repetitions: 0,
        intervalDays: 0,
        easeFactor: newEase,
        dueDateMillis: nowMillis + 10 * _minuteMillis,
        isLearned: true,
      );
    }

    final newRepetitions = v.repetitions + 1;
    final int newInterval;
    if (newRepetitions == 1) {
      newInterval = 1;
    } else if (newRepetitions == 2) {
      newInterval = 6;
    } else {
      newInterval = (v.intervalDays * newEase).round();
    }

    return v.copyWith(
      repetitions: newRepetitions,
      intervalDays: newInterval,
      easeFactor: newEase,
      dueDateMillis: nowMillis + newInterval * _dayMillis,
      isLearned: true,
    );
  }
}

@freezed
class FlashcardReviewInput extends BaseInput with _$FlashcardReviewInput {
  const factory FlashcardReviewInput({
    required Vocabulary vocabulary,
    required ReviewGrade grade,
    required int nowMillis,
  }) = _FlashcardReviewInput;
}

@freezed
class FlashcardReviewOutput extends BaseOutput with _$FlashcardReviewOutput {
  const factory FlashcardReviewOutput({
    required Vocabulary vocabulary,
  }) = _FlashcardReviewOutput;
}
