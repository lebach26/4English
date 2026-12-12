import 'package:freezed_annotation/freezed_annotation.dart';

part 'vocabulary.freezed.dart';

/// Một mục từ vựng trong app học tiếng Anh.
///
/// Tham khảo cấu trúc dữ liệu của 4English (word + phiên âm + nghĩa + ví dụ),
/// bổ sung trạng thái lặp lại ngắt quãng (spaced repetition) theo thuật toán
/// SM-2 để phục vụ tính năng flashcard học offline.
@freezed
class Vocabulary with _$Vocabulary {
  const factory Vocabulary({
    @Default(0) int id,

    /// Từ tiếng Anh, ví dụ "benevolent".
    @Default('') String word,

    /// Phiên âm IPA, ví dụ "/bəˈnevələnt/".
    @Default('') String phonetic,

    /// URL audio phát âm (nếu có).
    @Default('') String audioUrl,

    /// Loại từ: noun, verb, adjective...
    @Default('') String partOfSpeech,

    /// Định nghĩa tiếng Anh.
    @Default('') String definitionEn,

    /// Nghĩa tiếng Việt (hiển thị chính).
    @Default('') String meaning,

    /// Câu ví dụ tiếng Anh.
    @Default('') String example,

    /// Các từ đồng nghĩa/tương tự (phân tách bằng dấu phẩy).
    @Default('') String synonyms,

    /// Dạng chia động từ bất quy tắc "V1 / V2 / V3" (rỗng nếu không phải).
    @Default('') String verbForms,

    /// Chủ đề/nhóm từ, ví dụ "Business", "Technology".
    @Default('') String topic,

    /// Mức CEFR (A1..C2) nếu có.
    @Default('') String cefr,

    /// URL/đường dẫn ảnh minh hoạ (để trống, bổ sung sau).
    @Default('') String imageUrl,

    // ----- Trạng thái spaced repetition (SM-2) -----

    /// Số lần ôn đúng liên tiếp. Reset về 0 khi trả lời sai.
    @Default(0) int repetitions,

    /// Khoảng cách tới lần ôn kế tiếp (số ngày).
    @Default(0) int intervalDays,

    /// Hệ số dễ (ease factor) của SM-2. Khởi tạo 2.5, không nhỏ hơn 1.3.
    @Default(2.5) double easeFactor,

    /// Thời điểm đến hạn ôn kế tiếp (epoch millis). 0 = chưa học lần nào.
    @Default(0) int dueDateMillis,

    /// Đã học qua ít nhất một lần hay chưa.
    @Default(false) bool isLearned,
  }) = _Vocabulary;

  const Vocabulary._();

  /// Từ này đã đến hạn ôn tại thời điểm [nowMillis] chưa.
  /// Từ chưa học (dueDateMillis == 0) luôn coi là đến hạn.
  bool isDue(int nowMillis) => dueDateMillis == 0 || dueDateMillis <= nowMillis;
}

/// Chất lượng trả lời khi ôn một thẻ, ánh xạ sang điểm SM-2 (0..5).
enum ReviewGrade {
  /// Quên hẳn — học lại từ đầu.
  again(0),

  /// Nhớ nhưng khó.
  hard(3),

  /// Nhớ bình thường.
  good(4),

  /// Nhớ dễ dàng.
  easy(5);

  const ReviewGrade(this.score);

  /// Điểm chất lượng SM-2 tương ứng (q).
  final int score;
}
