import 'package:domain/domain.dart';

/// Đọc/ghi JSON cho thực thể Gaplai. Tách khỏi domain để domain không phụ thuộc
/// vào định dạng lưu trữ.
///
/// Đọc phải chịu được dữ liệu thiếu trường (bản ghi cũ): mọi trường không bắt
/// buộc đều có giá trị mặc định.
class GaplaiJson {
  const GaplaiJson._();

  static String? _date(DateTime? d) => d?.toIso8601String();

  static DateTime _parseDate(Object? v, [DateTime? fallback]) =>
      (v is String ? DateTime.tryParse(v) : null) ??
      fallback ??
      DateTime.fromMillisecondsSinceEpoch(0);

  static DateTime? _parseDateOrNull(Object? v) =>
      v is String ? DateTime.tryParse(v) : null;

  static T _enum<T extends Enum>(List<T> values, Object? name, T fallback) {
    for (final v in values) {
      if (v.name == name) {
        return v;
      }
    }

    return fallback;
  }

  static double _double(Object? v, [double fallback = 0]) =>
      v is num ? v.toDouble() : fallback;

  static int _int(Object? v, [int fallback = 0]) =>
      v is num ? v.toInt() : fallback;

  // ------------------------------------------------------------------ Article

  static Map<String, Object?> article(Article a) => {
        'id': a.id,
        'url': a.url,
        'title': a.title,
        'domain': a.domain,
        'paragraphs': a.paragraphs,
        'display': a.display.name,
        'isSample': a.isSample,
        'firstOpenedAt': _date(a.firstOpenedAt),
        'lastReadAt': _date(a.lastReadAt),
        'position': a.position,
        'progress': a.progress,
        'status': a.status.name,
        'hiddenFromContinue': a.hiddenFromContinue,
        'hasBeenRead': a.hasBeenRead,
        'origin': a.origin,
        'openCount': a.openCount,
        if (a.blocks.isNotEmpty) 'blocks': a.blocks.map(block).toList(),
        if (a.links.isNotEmpty)
          'links': [
            for (final l in a.links) [l.paragraph, l.start, l.end, l.href],
          ],
      };

  /// Khối nội dung (YC-1.5a): khóa ngắn vì bài dài có vài nghìn khối.
  static Map<String, Object?> block(ContentBlock b) => {
        'k': b.kind.name,
        if (b.paragraph >= 0) 'p': b.paragraph,
        if (b.level != 0) 'l': b.level,
        if (b.ordinal != null) 'o': b.ordinal,
        if (b.rows.isNotEmpty) 'r': b.rows,
        if (b.code.isNotEmpty) 'c': b.code,
        if (b.src != null) 's': b.src,
        if (b.caption.isNotEmpty) 'cap': b.caption,
        if (b.width != null) 'w': b.width,
        if (b.height != null) 'h': b.height,
        if (b.kind == ContentBlockKind.embed) 'e': b.embedKind.name,
      };

  /// `null` khi khối hỏng hoặc trỏ ra ngoài [paragraphCount] — bỏ qua thay
  /// vì làm sập màn đọc.
  static ContentBlock? blockFrom(Object? raw, int paragraphCount) {
    if (raw is! Map) {
      return null;
    }
    ContentBlockKind? kind;
    for (final v in ContentBlockKind.values) {
      if (v.name == raw['k']) {
        kind = v;
      }
    }
    bool inRange(Object? i) => i is int && i >= -1 && i < paragraphCount;
    switch (kind) {
      case null:
        return null;
      case ContentBlockKind.paragraph:
      case ContentBlockKind.heading:
      case ContentBlockKind.listItem:
      case ContentBlockKind.quote:
        final p = raw['p'];
        if (p is! int || !inRange(p) || p < 0) {
          return null;
        }

        return ContentBlock.text(
          kind,
          p,
          level: _int(raw['l']),
          ordinal: raw['o'] is num ? (raw['o'] as num).toInt() : null,
        );
      case ContentBlockKind.table:
        final rows = <List<int>>[
          for (final r in (raw['r'] as List?) ?? const [])
            if (r is List) [for (final c in r) inRange(c) ? c as int : -1],
        ];

        return rows.isEmpty ? null : ContentBlock.table(rows);
      case ContentBlockKind.code:
        final code = raw['c'];

        return code is String ? ContentBlock.code(code) : null;
      case ContentBlockKind.image:
        final src = raw['s'];
        if (src is! String || src.isEmpty) {
          return null;
        }

        return ContentBlock.image(
          src,
          caption: raw['cap'] as String? ?? '',
          width: raw['w'] is num ? (raw['w'] as num).toInt() : null,
          height: raw['h'] is num ? (raw['h'] as num).toInt() : null,
        );
      case ContentBlockKind.embed:
        return ContentBlock.embed(
          _enum(EmbedKind.values, raw['e'], EmbedKind.embed),
        );
    }
  }

  static Article articleFrom(Map<String, Object?> j) {
    final paragraphs =
        (j['paragraphs'] as List?)?.whereType<String>().toList() ?? const [];

    return _articleFrom(j, paragraphs);
  }

  static Article _articleFrom(
          Map<String, Object?> j, List<String> paragraphs) =>
      Article(
        id: j['id'] as String? ?? '',
        url: j['url'] as String? ?? '',
        title: j['title'] as String? ?? '',
        domain: j['domain'] as String? ?? '',
        paragraphs: paragraphs,
        blocks: [
          for (final raw in (j['blocks'] as List?) ?? const [])
            if (blockFrom(raw, paragraphs.length) case final b?) b,
        ],
        links: [
          for (final raw in (j['links'] as List?) ?? const [])
            if (raw is List &&
                raw.length == 4 &&
                raw[0] is int &&
                (raw[0] as int) < paragraphs.length &&
                raw[1] is int &&
                raw[2] is int &&
                raw[3] is String)
              TextLink(
                paragraph: raw[0] as int,
                start: raw[1] as int,
                end: raw[2] as int,
                href: raw[3] as String,
              ),
        ],
        display:
            _enum(ArticleDisplay.values, j['display'], ArticleDisplay.reader),
        isSample: j['isSample'] == true,
        firstOpenedAt: _parseDate(j['firstOpenedAt']),
        lastReadAt: _parseDate(j['lastReadAt']),
        position: _double(j['position']),
        progress: _double(j['progress']),
        status: _enum(ArticleStatus.values, j['status'], ArticleStatus.reading),
        hiddenFromContinue: j['hiddenFromContinue'] == true,
        hasBeenRead: j['hasBeenRead'] == true,
        origin: j['origin'] as String?,
        openCount: _int(j['openCount']),
      );

  // ---------------------------------------------------------------- SavedItem

  static Map<String, Object?> sentence(SourceSentence s) => {
        'id': s.id,
        'surface': s.surface,
        'sentence': s.sentence,
        'sense': s.sense,
        'articleId': s.articleId,
        'articleTitle': s.articleTitle,
        'articleUrl': s.articleUrl,
        'savedAt': _date(s.savedAt),
      };

  static SourceSentence sentenceFrom(Map<String, Object?> j) => SourceSentence(
        id: j['id'] as String? ?? '',
        surface: j['surface'] as String? ?? '',
        sentence: j['sentence'] as String? ?? '',
        sense: j['sense'] as String? ?? '',
        articleId: j['articleId'] as String?,
        articleTitle: j['articleTitle'] as String?,
        articleUrl: j['articleUrl'] as String?,
        savedAt: _parseDate(j['savedAt']),
      );

  static Map<String, Object?> review(ReviewSchedule r) => {
        'dueAt': _date(r.dueAt),
        'step': r.step,
        'rememberedCount': r.rememberedCount,
        'forgotCount': r.forgotCount,
        'streak': r.streak,
        'lastIntervalDays': r.lastIntervalDays,
      };

  static ReviewSchedule reviewFrom(Map<String, Object?> j) => ReviewSchedule(
        dueAt: _parseDate(j['dueAt']),
        step: _int(j['step']),
        rememberedCount: _int(j['rememberedCount']),
        forgotCount: _int(j['forgotCount']),
        streak: _int(j['streak']),
        lastIntervalDays: _int(j['lastIntervalDays'], 1),
      );

  static Map<String, Object?> item(SavedItem i) => {
        'id': i.id,
        'lemma': i.lemma,
        'isPhrase': i.isPhrase,
        'ipa': i.ipa,
        'partOfSpeech': i.partOfSpeech,
        'dictionaryExample': i.dictionaryExample,
        'createdAt': _date(i.createdAt),
        'sentences': i.sentences.map(sentence).toList(),
        'review': review(i.review),
      };

  static SavedItem itemFrom(Map<String, Object?> j) {
    final createdAt = _parseDate(j['createdAt']);

    return SavedItem(
      id: j['id'] as String? ?? '',
      lemma: j['lemma'] as String? ?? '',
      isPhrase: j['isPhrase'] == true,
      ipa: j['ipa'] as String? ?? '',
      partOfSpeech: j['partOfSpeech'] as String? ?? '',
      dictionaryExample: j['dictionaryExample'] as String? ?? '',
      createdAt: createdAt,
      sentences: (j['sentences'] as List?)
              ?.whereType<Map>()
              .map((m) => sentenceFrom(m.cast<String, Object?>()))
              .toList() ??
          const [],
      review: j['review'] is Map
          ? reviewFrom((j['review'] as Map).cast<String, Object?>())
          : ReviewSchedule(dueAt: createdAt),
    );
  }

  // --------------------------------------------------------------- Review log

  static Map<String, Object?> logEntry(ReviewLogEntry e) => {
        'id': e.id,
        'itemId': e.itemId,
        'cardType': e.cardType.name,
        'remembered': e.remembered,
        'at': _date(e.at),
        'undone': e.undone,
      };

  static ReviewLogEntry logEntryFrom(Map<String, Object?> j) => ReviewLogEntry(
        id: j['id'] as String? ?? '',
        itemId: j['itemId'] as String? ?? '',
        cardType: _enum(CardType.values, j['cardType'], CardType.bySentence),
        remembered: j['remembered'] == true,
        at: _parseDate(j['at']),
        undone: j['undone'] == true,
      );

  // ----------------------------------------------------------------- Settings

  static Map<String, Object?> settings(AppSettings s) => {
        'installId': s.installId,
        'consent': s.consent == null
            ? null
            : {
                'granted': s.consent!.granted,
                'at': _date(s.consent!.at),
                'policyVersion': s.consent!.policyVersion,
              },
        'consentWithdrawnAt': _date(s.consentWithdrawnAt),
        'onboardingDone': s.onboardingDone,
        'coachMarkSeen': s.coachMarkSeen,
        'hasOpenedOwnArticle': s.hasOpenedOwnArticle,
        'quickOpen': s.quickOpen.name,
        'display': {
          'fontSize': s.display.fontSize,
          'font': s.display.font.name,
          'background': s.display.background.name,
        },
        'cardType': s.cardType.name,
        'vocabSort': s.vocabSort.name,
        'lastOpenedAt': _date(s.lastOpenedAt),
        'previousOpenedAt': _date(s.previousOpenedAt),
        'resumeArticleId': s.resumeArticleId,
        'resumeAt': _date(s.resumeAt),
      };

  static AppSettings settingsFrom(
    Map<String, Object?> j, {
    required String fallbackInstallId,
  }) {
    final consent = j['consent'];
    final display = j['display'];

    return AppSettings(
      installId: j['installId'] as String? ?? fallbackInstallId,
      consent: consent is Map
          ? ConsentRecord(
              granted: consent['granted'] == true,
              at: _parseDate(consent['at']),
              policyVersion: consent['policyVersion'] as String? ?? '',
            )
          : null,
      consentWithdrawnAt: _parseDateOrNull(j['consentWithdrawnAt']),
      onboardingDone: j['onboardingDone'] == true,
      coachMarkSeen: j['coachMarkSeen'] == true,
      hasOpenedOwnArticle: j['hasOpenedOwnArticle'] == true,
      quickOpen: _enum(QuickOpenMode.values, j['quickOpen'], QuickOpenMode.fab),
      display: display is Map
          ? ReaderDisplay(
              fontSize: _double(
                display['fontSize'],
                ReaderDisplay.defaultFontSize,
              ),
              font: _enum(ReaderFont.values, display['font'], ReaderFont.serif),
              background: _enum(
                ReaderBackground.values,
                display['background'],
                ReaderBackground.system,
              ),
            )
          : const ReaderDisplay(),
      cardType: _enum(CardType.values, j['cardType'], CardType.bySentence),
      vocabSort: _enum(VocabSort.values, j['vocabSort'], VocabSort.newest),
      lastOpenedAt: _parseDateOrNull(j['lastOpenedAt']),
      previousOpenedAt: _parseDateOrNull(j['previousOpenedAt']),
      resumeArticleId: j['resumeArticleId'] as String?,
      resumeAt: _parseDateOrNull(j['resumeAt']),
    );
  }
}
