import 'package:domain/domain.dart';

import '../common_view/gaplai/reader_block.dart';

/// Tiện ích chữ của bài — dùng chung cho thẻ Đọc tiếp và màn đọc, để cả hai
/// tách câu cùng một cách ([ReaderBlockModel.parse]).
class ArticleText {
  const ArticleText._();

  /// Câu đầu bài — thẻ Đọc tiếp khi bài chưa được đọc (YC-8.9).
  static String firstSentence(Article article) =>
      sentenceAt(article.paragraphs, 0);

  /// Câu tại vị trí đọc [position] (0–1) — "Bạn dừng ở đây" (YC-8.9).
  static String sentenceAt(List<String> paragraphs, double position) {
    final sentences = <String>[];
    final lengths = <int>[];
    for (final p in paragraphs) {
      final model = ReaderBlockModel.parse(p);
      for (final s in model.sentences) {
        final text = p.substring(s.start, s.end).trim();
        if (text.isNotEmpty) {
          sentences.add(text);
          lengths.add(text.length);
        }
      }
    }
    if (sentences.isEmpty) {
      return '';
    }

    final total = lengths.fold<int>(0, (a, b) => a + b);
    final target = (position.clamp(0.0, 1.0) * total).floor();
    var cursor = 0;
    for (var i = 0; i < sentences.length; i++) {
      cursor += lengths[i];
      if (cursor > target) {
        return sentences[i];
      }
    }

    return sentences.last;
  }
}
