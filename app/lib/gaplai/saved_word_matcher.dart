import 'package:domain/domain.dart';

import '../common_view/gaplai/reader_block.dart';

/// Tìm các mục đã lưu xuất hiện trong bài — requirements YC-2.10.
///
/// - Từ: tô mọi dạng của từ gốc đã lưu (đã lưu run thì gặp ran cũng tô).
/// - Cụm: tô khi các từ của cụm đứng liền nhau, kể cả khi từ đầu cụm ở dạng
///   chia (rolled out); không cần tô cụm bị tách (roll it out).
///
/// Tính một lần khi dựng bài hoặc khi Sổ từ đổi, không tô dần trước mắt người
/// đọc (Hệ thống thiết kế, HighlightMark — "Hiệu năng"; NFR-13).
class SavedWordMatcher {
  SavedWordMatcher(Iterable<SavedItem> items) {
    for (final item in items) {
      final lemma = item.lemma.toLowerCase().trim();
      if (lemma.isEmpty) {
        continue;
      }
      final parts = lemma.split(RegExp(r'\s+'));
      if (parts.length == 1) {
        _words.add(lemma);
      } else {
        _phrases.add(parts);
      }
    }
  }

  static const Lemmatizer _lemmatizer = Lemmatizer();

  final Set<String> _words = {};
  final List<List<String>> _phrases = [];

  /// Bộ nhớ đệm từ → các từ gốc có thể có, vì bài dài lặp lại nhiều từ.
  final Map<String, Set<String>> _lemmaCache = {};

  bool get isEmpty => _words.isEmpty && _phrases.isEmpty;

  Set<String> _lemmasOf(String word) =>
      _lemmaCache.putIfAbsent(word.toLowerCase(), () => _lemmatizer.lemmasOf(word));

  /// Vị trí đầu (trong đoạn) của các từ cần tô.
  Set<int> savedStartsIn(ReaderBlockModel block) {
    final starts = <int>{};
    if (isEmpty) {
      return starts;
    }

    for (final sentence in block.sentences) {
      final words = sentence.words;
      for (var i = 0; i < words.length; i++) {
        final lemmas = _lemmasOf(words[i].text);
        if (lemmas.any(_words.contains)) {
          starts.add(words[i].start);
        }
        for (final phrase in _phrases) {
          if (i + phrase.length > words.length || !lemmas.contains(phrase[0])) {
            continue;
          }
          var match = true;
          for (var k = 1; k < phrase.length; k++) {
            if (words[i + k].key != phrase[k]) {
              match = false;
              break;
            }
          }
          if (match) {
            for (var k = 0; k < phrase.length; k++) {
              starts.add(words[i + k].start);
            }
          }
        }
      }
    }

    return starts;
  }

  /// Các mục (theo từ gốc) xuất hiện ở ít nhất một đoạn — dòng "Trong bài này
  /// bạn gặp lại N từ đã lưu" của khối Xong bài (YC-10.12).
  Set<String> lemmasIn(List<ReaderBlockModel> blocks) {
    final found = <String>{};
    for (final block in blocks) {
      for (final sentence in block.sentences) {
        final words = sentence.words;
        for (var i = 0; i < words.length; i++) {
          final lemmas = _lemmasOf(words[i].text);
          found.addAll(lemmas.where(_words.contains));
          for (final phrase in _phrases) {
            if (i + phrase.length > words.length ||
                !lemmas.contains(phrase[0])) {
              continue;
            }
            var match = true;
            for (var k = 1; k < phrase.length; k++) {
              if (words[i + k].key != phrase[k]) {
                match = false;
                break;
              }
            }
            if (match) {
              found.add(phrase.join(' '));
            }
          }
        }
      }
    }

    return found;
  }
}
