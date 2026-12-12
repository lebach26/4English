import '../entity/gaplai_entities.dart';

/// Một khả năng từ gốc cho chữ người dùng chạm.
class LemmaCandidate {
  const LemmaCandidate(this.lemma, this.form);

  final String lemma;
  final WordForm form;

  @override
  bool operator ==(Object other) =>
      other is LemmaCandidate && other.lemma == lemma && other.form == form;

  @override
  int get hashCode => Object.hash(lemma, form);
}

/// Chuẩn hóa chữ được chạm và sinh các từ gốc có thể có.
///
/// - YC-2.13: bỏ dấu câu dính kèm, tách sở hữu cách ('s) và dạng viết tắt
///   (don't, it's), đưa về chữ thường.
/// - YC-2.2: tra theo từ gốc và cho biết dạng từ ("ran: quá khứ của run").
///
/// Đây là quy tắc chia có quy luật cộng bảng bất quy tắc thường gặp; gói từ
/// điển chính thức (requirements §5.1, chờ P0-3) sẽ có bảng dạng từ đầy đủ.
class Lemmatizer {
  const Lemmatizer();

  static final RegExp _edgePunctuation =
      RegExp(r"^[^a-z0-9]+|[^a-z0-9]+$", caseSensitive: false);

  /// Chuẩn hóa: chữ thường, bỏ dấu câu quanh từ, bỏ 's / viết tắt.
  String normalize(String raw) {
    var w = raw
        .trim()
        .replaceAll('’', "'")
        .replaceAll('‘', "'")
        .toLowerCase()
        .replaceAll(_edgePunctuation, '');
    if (w.isEmpty) {
      return w;
    }

    // Viết tắt phủ định: don't → do, can't → can, won't → will.
    const negations = {"can't": 'can', "won't": 'will', "shan't": 'shall'};
    if (negations.containsKey(w)) {
      return negations[w]!;
    }
    if (w.endsWith("n't")) {
      return w.substring(0, w.length - 3);
    }

    // it's, he'll, we're, they've, I'd, I'm, Anna's → bỏ phần sau dấu nháy.
    final apostrophe = w.indexOf("'");
    if (apostrophe > 0) {
      w = w.substring(0, apostrophe);
    }

    return w;
  }

  /// Các khả năng từ gốc, theo thứ tự ưu tiên. Phần tử đầu là chính từ đó.
  List<LemmaCandidate> candidates(String raw) {
    final w = normalize(raw);
    if (w.isEmpty) {
      return const [];
    }

    final out = <LemmaCandidate>[LemmaCandidate(w, WordForm.base)];
    void add(String lemma, WordForm form) {
      if (lemma.length >= 2) {
        out.add(LemmaCandidate(lemma, form));
      }
    }

    final irregular = _irregular[w];
    if (irregular != null) {
      for (final entry in irregular) {
        add(entry.lemma, entry.form);
      }
    }

    String? doubled(String stem) =>
        stem.length >= 3 && stem[stem.length - 1] == stem[stem.length - 2]
            ? stem.substring(0, stem.length - 1)
            : null;

    if (w.endsWith('ies') && w.length > 4) {
      add('${w.substring(0, w.length - 3)}y', WordForm.plural);
    }
    if (w.endsWith('es') && w.length > 3) {
      add(w.substring(0, w.length - 2), WordForm.plural);
    }
    if (w.endsWith('s') && !w.endsWith('ss') && w.length > 3) {
      add(w.substring(0, w.length - 1), WordForm.plural);
    }
    if (w.endsWith('ing') && w.length > 5) {
      final stem = w.substring(0, w.length - 3);
      add(stem, WordForm.ing);
      add('${stem}e', WordForm.ing);
      final d = doubled(stem);
      if (d != null) {
        add(d, WordForm.ing);
      }
    }
    if (w.endsWith('ied') && w.length > 4) {
      add('${w.substring(0, w.length - 3)}y', WordForm.past);
    }
    if (w.endsWith('ed') && w.length > 4) {
      final stem = w.substring(0, w.length - 2);
      add(stem, WordForm.past);
      add('${stem}e', WordForm.past);
      final d = doubled(stem);
      if (d != null) {
        add(d, WordForm.past);
      }
    }
    if (w.endsWith('ier') && w.length > 4) {
      add('${w.substring(0, w.length - 3)}y', WordForm.comparative);
    }
    if (w.endsWith('iest') && w.length > 5) {
      add('${w.substring(0, w.length - 4)}y', WordForm.superlative);
    }
    if (w.endsWith('er') && w.length > 4) {
      final stem = w.substring(0, w.length - 2);
      add(stem, WordForm.comparative);
      add('${stem}e', WordForm.comparative);
      final d = doubled(stem);
      if (d != null) {
        add(d, WordForm.comparative);
      }
    }
    if (w.endsWith('est') && w.length > 5) {
      final stem = w.substring(0, w.length - 3);
      add(stem, WordForm.superlative);
      add('${stem}e', WordForm.superlative);
      final d = doubled(stem);
      if (d != null) {
        add(d, WordForm.superlative);
      }
    }

    final seen = <String>{};

    return out.where((c) => seen.add(c.lemma)).toList();
  }

  /// Mọi từ gốc có thể của [raw] — dùng để tô từ đã lưu ở dạng chia (YC-2.10).
  Set<String> lemmasOf(String raw) =>
      candidates(raw).map((c) => c.lemma).toSet();

  static const _past = WordForm.past;
  static const _pp = WordForm.pastParticiple;
  static const _pl = WordForm.plural;
  static const _cmp = WordForm.comparative;
  static const _sup = WordForm.superlative;
  static const _third = WordForm.thirdPerson;
  static const _ing = WordForm.ing;

  /// Bảng dạng bất quy tắc hay gặp. Một dạng có thể ứng với nhiều từ gốc
  /// (left: leave; saw: see) — YC-2.3.
  static const Map<String, List<LemmaCandidate>> _irregular = {
    'is': [LemmaCandidate('be', _third)],
    'are': [LemmaCandidate('be', WordForm.base)],
    'am': [LemmaCandidate('be', WordForm.base)],
    'was': [LemmaCandidate('be', _past)],
    'were': [LemmaCandidate('be', _past)],
    'been': [LemmaCandidate('be', _pp)],
    'being': [LemmaCandidate('be', _ing)],
    'has': [LemmaCandidate('have', _third)],
    'had': [LemmaCandidate('have', _past)],
    'does': [LemmaCandidate('do', _third)],
    'did': [LemmaCandidate('do', _past)],
    'done': [LemmaCandidate('do', _pp)],
    'went': [LemmaCandidate('go', _past)],
    'gone': [LemmaCandidate('go', _pp)],
    'goes': [LemmaCandidate('go', _third)],
    'said': [LemmaCandidate('say', _past)],
    'made': [LemmaCandidate('make', _past)],
    'came': [LemmaCandidate('come', _past)],
    'took': [LemmaCandidate('take', _past)],
    'taken': [LemmaCandidate('take', _pp)],
    'got': [LemmaCandidate('get', _past)],
    'gotten': [LemmaCandidate('get', _pp)],
    'saw': [LemmaCandidate('see', _past)],
    'seen': [LemmaCandidate('see', _pp)],
    'knew': [LemmaCandidate('know', _past)],
    'known': [LemmaCandidate('know', _pp)],
    'gave': [LemmaCandidate('give', _past)],
    'given': [LemmaCandidate('give', _pp)],
    'found': [LemmaCandidate('find', _past)],
    'thought': [LemmaCandidate('think', _past)],
    'told': [LemmaCandidate('tell', _past)],
    'became': [LemmaCandidate('become', _past)],
    'left': [LemmaCandidate('leave', _past)],
    'felt': [LemmaCandidate('feel', _past)],
    'brought': [LemmaCandidate('bring', _past)],
    'began': [LemmaCandidate('begin', _past)],
    'begun': [LemmaCandidate('begin', _pp)],
    'kept': [LemmaCandidate('keep', _past)],
    'held': [LemmaCandidate('hold', _past)],
    'wrote': [LemmaCandidate('write', _past)],
    'written': [LemmaCandidate('write', _pp)],
    'stood': [LemmaCandidate('stand', _past)],
    'heard': [LemmaCandidate('hear', _past)],
    'meant': [LemmaCandidate('mean', _past)],
    'met': [LemmaCandidate('meet', _past)],
    'paid': [LemmaCandidate('pay', _past)],
    'ran': [LemmaCandidate('run', _past)],
    'sat': [LemmaCandidate('sit', _past)],
    'spoke': [LemmaCandidate('speak', _past)],
    'spoken': [LemmaCandidate('speak', _pp)],
    'spent': [LemmaCandidate('spend', _past)],
    'understood': [LemmaCandidate('understand', _past)],
    'won': [LemmaCandidate('win', _past)],
    'bought': [LemmaCandidate('buy', _past)],
    'caught': [LemmaCandidate('catch', _past)],
    'taught': [LemmaCandidate('teach', _past)],
    'built': [LemmaCandidate('build', _past)],
    'sent': [LemmaCandidate('send', _past)],
    'lost': [LemmaCandidate('lose', _past)],
    'drove': [LemmaCandidate('drive', _past)],
    'driven': [LemmaCandidate('drive', _pp)],
    'ate': [LemmaCandidate('eat', _past)],
    'eaten': [LemmaCandidate('eat', _pp)],
    'fell': [LemmaCandidate('fall', _past)],
    'fallen': [LemmaCandidate('fall', _pp)],
    'flew': [LemmaCandidate('fly', _past)],
    'flown': [LemmaCandidate('fly', _pp)],
    'drank': [LemmaCandidate('drink', _past)],
    'drunk': [LemmaCandidate('drink', _pp)],
    'grew': [LemmaCandidate('grow', _past)],
    'grown': [LemmaCandidate('grow', _pp)],
    'threw': [LemmaCandidate('throw', _past)],
    'thrown': [LemmaCandidate('throw', _pp)],
    'chose': [LemmaCandidate('choose', _past)],
    'chosen': [LemmaCandidate('choose', _pp)],
    'broke': [LemmaCandidate('break', _past)],
    'broken': [LemmaCandidate('break', _pp)],
    'wore': [LemmaCandidate('wear', _past)],
    'worn': [LemmaCandidate('wear', _pp)],
    'woke': [LemmaCandidate('wake', _past)],
    'woken': [LemmaCandidate('wake', _pp)],
    'rose': [LemmaCandidate('rise', _past)],
    'risen': [LemmaCandidate('rise', _pp)],
    'sold': [LemmaCandidate('sell', _past)],
    'better': [LemmaCandidate('good', _cmp), LemmaCandidate('well', _cmp)],
    'best': [LemmaCandidate('good', _sup), LemmaCandidate('well', _sup)],
    'worse': [LemmaCandidate('bad', _cmp)],
    'worst': [LemmaCandidate('bad', _sup)],
    'more': [LemmaCandidate('much', _cmp), LemmaCandidate('many', _cmp)],
    'most': [LemmaCandidate('much', _sup), LemmaCandidate('many', _sup)],
    'less': [LemmaCandidate('little', _cmp)],
    'least': [LemmaCandidate('little', _sup)],
    'further': [LemmaCandidate('far', _cmp)],
    'farther': [LemmaCandidate('far', _cmp)],
    'children': [LemmaCandidate('child', _pl)],
    'men': [LemmaCandidate('man', _pl)],
    'women': [LemmaCandidate('woman', _pl)],
    'feet': [LemmaCandidate('foot', _pl)],
    'teeth': [LemmaCandidate('tooth', _pl)],
    'mice': [LemmaCandidate('mouse', _pl)],
    'people': [LemmaCandidate('person', _pl)],
    'lives': [LemmaCandidate('life', _pl), LemmaCandidate('live', _third)],
    'leaves': [LemmaCandidate('leaf', _pl), LemmaCandidate('leave', _third)],
    'knives': [LemmaCandidate('knife', _pl)],
    'wives': [LemmaCandidate('wife', _pl)],
    'wolves': [LemmaCandidate('wolf', _pl)],
    'shelves': [LemmaCandidate('shelf', _pl)],
  };
}
