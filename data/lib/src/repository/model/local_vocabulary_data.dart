import 'package:objectbox/objectbox.dart';

/// Bản ghi từ vựng lưu trong ObjectBox (DB offline).
///
/// Giữ cả nội dung từ (word/phonetic/meaning/example) lẫn trạng thái spaced
/// repetition (repetitions/intervalDays/easeFactor/dueDate) để học offline.
@Entity()
class LocalVocabularyData {
  LocalVocabularyData({
    this.id = 0,
    this.word,
    this.phonetic,
    this.audioUrl,
    this.partOfSpeech,
    this.definitionEn,
    this.meaning,
    this.example,
    this.synonyms,
    this.verbForms,
    this.topic,
    this.cefr,
    this.imageUrl,
    this.repetitions,
    this.intervalDays,
    this.easeFactor,
    this.dueDateMillis,
    this.isLearned,
  });

  @Id()
  int id;

  /// Index để tránh seed trùng và tra cứu theo từ nhanh.
  @Index()
  String? word;

  String? phonetic;
  String? audioUrl;
  String? partOfSpeech;
  String? definitionEn;
  String? meaning;
  String? example;
  String? synonyms;
  String? verbForms;

  @Index()
  String? topic;

  String? cefr;
  String? imageUrl;

  int? repetitions;
  int? intervalDays;
  double? easeFactor;

  @Index()
  int? dueDateMillis;

  bool? isLearned;

  @override
  String toString() {
    return 'LocalVocabularyData(id: $id, word: $word, meaning: $meaning, '
        'repetitions: $repetitions, dueDateMillis: $dueDateMillis)';
  }
}
