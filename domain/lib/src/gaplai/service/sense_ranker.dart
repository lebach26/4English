import '../entity/gaplai_entities.dart';
import 'lemmatizer.dart';

/// Một nghĩa kèm điểm và lý do (để kiểm thử, gỡ lỗi; không hiện cho người
/// dùng).
class RankedSense {
  const RankedSense(this.sense, this.score, this.reasons, this.index);

  final DictionarySense sense;
  final double score;
  final List<String> reasons;

  /// Vị trí của nghĩa trong từ điển.
  final int index;
}

class SenseRanking {
  const SenseRanking(this.ranked, {required this.confident, this.guessedPos});

  final List<RankedSense> ranked;

  /// Nghĩa đầu vượt rõ nghĩa thứ hai VÀ có bằng chứng từ chính câu (từ loại
  /// hoặc từ trùng với ví dụ). Chỉ khi đó giao diện mới gợi ý "có thể hợp
  /// với câu này" — vẫn là gợi ý, không khẳng định.
  final bool confident;

  /// Từ loại đoán được từ câu, nếu có tín hiệu rõ.
  final String? guessedPos;
}

/// Xếp nghĩa của một từ theo câu đang đọc — không dùng mô hình AI.
///
/// Điểm là tổng các tín hiệu minh bạch:
///
/// | Tín hiệu | Điểm |
/// |---|---|
/// | Từ loại của nghĩa khớp từ loại đoán từ câu | + trọng số đoán (0–3) |
/// | Nghĩa trùng nghĩa phổ thông của gói hiện có (`meaning_vi`) | +1,5 |
/// | Mỗi từ (dạng gốc) của câu có trong ví dụ của nghĩa (tối đa 2) | +1 |
/// | Nhãn hiếm/chuyên ngành (từ cổ, từ lóng, kỹ thuật…) | −1 |
/// | Thứ tự trong từ điển (giữ ổn định khi bằng điểm) | −0,03 × vị trí |
///
/// Đoán từ loại dựa vào từ đứng trước/sau (the/a → danh từ; to/can/will →
/// động từ; very → tính từ…) và hậu tố. Đây là gợi ý; nghĩa khác vẫn hiện đủ.
class SenseRanker {
  const SenseRanker();

  static const Lemmatizer _lemmatizer = Lemmatizer();

  static final RegExp _token = RegExp(r"[A-Za-z][A-Za-z'’-]*");

  static const Set<String> _determiners = {
    'a',
    'an',
    'the',
    'this',
    'that',
    'these',
    'those',
    'some',
    'any',
    'every',
    'each',
    'no',
    'another',
    'such',
    'what',
    'which',
    'whose',
  };
  static const Set<String> _possessives = {
    'my',
    'your',
    'his',
    'her',
    'its',
    'our',
    'their',
  };
  static const Set<String> _verbCues = {
    'can',
    'could',
    'will',
    'would',
    'shall',
    'should',
    'may',
    'might',
    'must',
    'do',
    'does',
    'did',
    "don't",
    "doesn't",
    "didn't",
    'cannot',
    "won't",
    "can't",
    "couldn't",
    "shouldn't",
    "wouldn't",
    'let',
    'please',
  };
  static const Set<String> _subjects = {
    'i',
    'you',
    'we',
    'they',
    'he',
    'she',
    'it',
    'who',
  };
  static const Set<String> _intensifiers = {
    'very',
    'too',
    'so',
    'quite',
    'really',
    'more',
    'most',
    'less',
    'least',
    'extremely',
    'rather',
    'pretty',
    'fairly',
    'incredibly',
  };
  static const Set<String> _beForms = {
    'is',
    'are',
    'was',
    'were',
    'be',
    'been',
    'being',
    'am',
    "it's",
    "that's",
    "he's",
    "she's",
    "they're",
    "we're",
    "you're",
    "i'm",
  };
  static const Set<String> _haveForms = {'have', 'has', 'had', "'ve"};
  static const Set<String> _objects = {
    'the',
    'a',
    'an',
    'his',
    'her',
    'their',
    'its',
    'my',
    'your',
    'our',
    'them',
    'it',
    'me',
    'us',
    'him',
    'this',
    'that',
    'these',
    'those',
  };
  static const Set<String> _stopwords = {
    'a',
    'an',
    'the',
    'and',
    'or',
    'but',
    'of',
    'to',
    'in',
    'on',
    'at',
    'for',
    'with',
    'by',
    'from',
    'as',
    'is',
    'are',
    'was',
    'were',
    'be',
    'been',
    'it',
    'this',
    'that',
    'he',
    'she',
    'they',
    'we',
    'i',
    'you',
    'his',
    'her',
    'their',
    'its',
    'our',
    'my',
    'your',
    'not',
    'no',
    'so',
    'do',
    'does',
    'did',
    'have',
    'has',
    'had',
    'will',
    'would',
    'can',
    'could',
    'one',
    'there',
    'than',
    'then',
    'into',
    'up',
    'out',
    'about',
  };

  /// Nhãn làm nghĩa ít gặp với người đọc báo thông thường.
  static const List<String> _rareTags = [
    'từ cổ',
    'từ hiếm',
    'từ lóng',
    'thông tục',
    'kỹ thuật',
    'kĩ thuật',
    'ngành',
    'đánh bài',
    'hàng hải',
    'hàng không',
    'quân sự',
    'sinh vật',
    'thực vật',
    'động vật',
    'giải phẫu',
    'y học',
    'hoá học',
    'hóa học',
    'toán',
    'vật lý',
    'vật lí',
    'địa lý',
    'tech',
    'econ',
    'thơ ca',
    'tiếng địa phương',
    'đùa cợt',
    'mỉa mai',
  ];

  SenseRanking rank({
    required List<DictionarySense> senses,
    required String sentence,
    required String surface,
    String preferred = '',
  }) {
    if (senses.isEmpty) {
      return const SenseRanking([], confident: false);
    }
    final tokens = [
      for (final m in _token.allMatches(sentence)) m.group(0)!.toLowerCase(),
    ];
    final target = surface.toLowerCase().replaceAll(RegExp(r"[^a-z'’-]"), '');
    final index = tokens.indexOf(target);
    final posWeights =
        index < 0 ? const <String, double>{} : guessPos(tokens, index);
    final contextLemmas = <String>{
      for (var i = 0; i < tokens.length; i++)
        if (i != index && !_stopwords.contains(tokens[i]))
          ..._lemmatizer.lemmasOf(tokens[i]),
    };
    final preferredChunks = _chunks(preferred);

    final ranked = <RankedSense>[];
    for (var i = 0; i < senses.length; i++) {
      final s = senses[i];
      var score = -0.03 * i;
      final reasons = <String>[];
      final posScore = posWeights[s.pos] ?? 0;
      if (posScore > 0) {
        score += posScore;
        reasons.add('pos:${s.pos}');
      }
      if (_matchesPreferred(s.text, preferredChunks)) {
        score += 1.5;
        reasons.add('common');
      }
      final overlap = _exampleOverlap(s, contextLemmas);
      if (overlap > 0) {
        score += overlap.clamp(0, 2).toDouble();
        reasons.add('example:$overlap');
      }
      if (_isRare(s.tags)) {
        score -= 1;
        reasons.add('rare');
      }
      ranked.add(RankedSense(s, score, reasons, i));
    }
    ranked.sort((a, b) {
      final byScore = b.score.compareTo(a.score);

      return byScore != 0 ? byScore : a.index.compareTo(b.index);
    });

    final top = ranked.first;
    final second = ranked.length > 1 ? ranked[1] : null;
    final fromSentence = top.reasons.any(
      (r) => r.startsWith('pos:') || r.startsWith('example:'),
    );
    final confident =
        second != null && fromSentence && top.score - second.score >= 0.75;
    String? guessed;
    if (posWeights.isNotEmpty) {
      final best =
          posWeights.entries.reduce((a, b) => a.value >= b.value ? a : b);
      guessed = best.value >= 1.5 ? best.key : null;
    }

    return SenseRanking(ranked, confident: confident, guessedPos: guessed);
  }

  /// Trọng số từ loại của từ ở vị trí [i] theo các từ xung quanh.
  static Map<String, double> guessPos(List<String> tokens, int i) {
    final w = <String, double>{};
    void add(String pos, double v) => w[pos] = (w[pos] ?? 0) + v;
    final word = tokens[i];
    final prev = i > 0 ? tokens[i - 1] : '';
    final prev2 = i > 1 ? tokens[i - 2] : '';
    final next = i + 1 < tokens.length ? tokens[i + 1] : '';

    if (_determiners.contains(prev) || _possessives.contains(prev)) {
      add('noun', 2);
      add('adjective', 0.5);
    }
    if (prev == 'to') {
      add('verb', 1.5);
    }
    if (_verbCues.contains(prev) ||
        (prev == 'not' && _verbCues.contains(prev2))) {
      add('verb', 2.5);
    }
    if (_subjects.contains(prev)) {
      add('verb', 2);
    }
    if (_intensifiers.contains(prev)) {
      add('adjective', 2);
      add('adverb', 1);
    }
    if (_beForms.contains(prev)) {
      if (word.endsWith('ing') || word.endsWith('ed')) {
        add('verb', 1.5);
      } else {
        add('adjective', 1.5);
        add('noun', 0.5);
      }
    }
    if (_haveForms.contains(prev) &&
        (word.endsWith('ed') || word.endsWith('en'))) {
      add('verb', 2);
    }
    if (word.endsWith('ly') && word.length > 4) {
      add('adverb', 1.5);
    }
    if (_objects.contains(next) && !_determiners.contains(prev)) {
      add('verb', 1);
    }
    if ((word.endsWith('ed') || word.endsWith('ing')) &&
        !_determiners.contains(prev) &&
        !_possessives.contains(prev)) {
      add('verb', 0.5);
    }

    return w;
  }

  static List<String> _chunks(String preferred) => preferred
      .toLowerCase()
      .replaceAll(RegExp(r'\([^)]*\)'), ' ')
      .split(RegExp(r'[;,/]+'))
      .map((c) => c.replaceAll(RegExp(r'\s+'), ' ').trim())
      .where((c) => c.length >= 3)
      .toList();

  static bool _matchesPreferred(String text, List<String> chunks) {
    if (chunks.isEmpty) {
      return false;
    }
    final t = text.toLowerCase();

    return chunks.any(t.contains);
  }

  static int _exampleOverlap(DictionarySense s, Set<String> context) {
    if (context.isEmpty || s.examples.isEmpty) {
      return 0;
    }
    final found = <String>{};
    for (final e in s.examples) {
      for (final m in _token.allMatches(e.en)) {
        final t = m.group(0)!.toLowerCase();
        if (_stopwords.contains(t)) {
          continue;
        }
        for (final lemma in _lemmatizer.lemmasOf(t)) {
          if (context.contains(lemma)) {
            found.add(lemma);
          }
        }
      }
    }

    return found.length;
  }

  static bool _isRare(List<String> tags) => tags.any(
        (t) => _rareTags.any((r) => t.toLowerCase().contains(r)),
      );
}
