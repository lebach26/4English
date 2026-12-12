// Thực thể của Gaplai Bản 0 — requirements §5.3 "Dữ liệu người dùng trên máy".
//
// Viết tay (không dùng freezed) vì đây là dữ liệu thuần, cần `copyWith` và so
// sánh đơn giản; tầng data tự lo việc đọc/ghi JSON. Mọi bản ghi có định danh
// duy nhất toàn cục và thời điểm tạo, để đồng bộ được ở Bản 2 (§5.3, NFR-11).

import 'article_content.dart';

/// Trạng thái đọc của một bài (YC-10.3).
enum ArticleStatus { reading, done }

/// Cách bài được hiển thị: chế độ đọc hay trang gốc (YC-1.5, YC-1.6).
enum ArticleDisplay { reader, original }

/// Kiểu thẻ Gặp lại (YC-5.3, YC-5.4).
enum CardType { bySentence, byWord }

/// Cách mở bài nhanh (YC-8.6).
enum QuickOpenMode { fab, field }

/// Nền đọc ở RD-03 (YC-1.11).
enum ReaderBackground { system, light, sepia, dark }

/// Phông bài đọc ở RD-03.
enum ReaderFont { serif, sans }

/// Cách sắp xếp Sổ từ (YC-8.3).
enum VocabSort { newest, az }

/// Một bài trong lịch sử đọc (YC-10.1).
class Article {
  const Article({
    required this.id,
    required this.url,
    required this.title,
    required this.domain,
    required this.firstOpenedAt,
    required this.lastReadAt,
    this.paragraphs = const [],
    this.display = ArticleDisplay.reader,
    this.isSample = false,
    this.position = 0,
    this.progress = 0,
    this.status = ArticleStatus.reading,
    this.hiddenFromContinue = false,
    this.hasBeenRead = false,
    this.origin,
    this.openCount = 0,
    this.blocks = const [],
    this.links = const [],
  });

  /// Link đã chuẩn hóa — hai link cùng bài cho cùng một id (YC-10.4).
  final String id;
  final String url;
  final String title;
  final String domain;

  /// Phần chữ đã tách để đọc offline (YC-1.9). Trống khi chỉ có trang gốc.
  final List<String> paragraphs;
  final ArticleDisplay display;
  final bool isSample;
  final DateTime firstOpenedAt;
  final DateTime lastReadAt;

  /// Vị trí đọc gần nhất, 0–1 (YC-1.8).
  final double position;

  /// Vị trí xa nhất đã đọc tới, 0–1 (YC-10.2).
  final double progress;
  final ArticleStatus status;

  /// Người dùng đã chọn "Không đọc tiếp bài này" (YC-8.9).
  final bool hiddenFromContinue;

  /// Đã từng cuộn đọc chưa — thẻ Đọc tiếp đổi "Bắt đầu đọc"/"Đọc tiếp".
  final bool hasBeenRead;

  /// Bài vào ứng dụng bằng cách nào (`share`, `paste_link`, `sample`) — giá
  /// trị `method` của lần mở đầu trong `article_opened` (events.json).
  final String? origin;

  /// Số lần nội dung bài đã hiện trên máy — `open_index` của `article_opened`.
  final int openCount;

  /// Cách xếp [paragraphs] ở chế độ đọc (YC-1.5a). Trống với bài mẫu và bài
  /// cũ: mỗi phần tử của [paragraphs] là một đoạn văn.
  final List<ContentBlock> blocks;

  /// Liên kết trong phần chữ (YC-1.5a).
  final List<TextLink> links;

  bool get isDone => status == ArticleStatus.done;

  /// Phần chữ còn lưu tạm trên máy (YC-1.9, YC-1.10).
  bool get hasContent => paragraphs.isNotEmpty;

  /// Các khối để hiển thị — luôn có, kể cả khi [blocks] trống.
  List<ContentBlock> get layout => blocks.isNotEmpty
      ? blocks
      : [
          for (var i = 0; i < paragraphs.length; i++)
            ContentBlock.text(ContentBlockKind.paragraph, i),
        ];

  /// Bỏ phần chữ lưu tạm (YC-1.10); lịch sử và tiến độ vẫn giữ.
  Article withoutContent() =>
      copyWith(paragraphs: const [], blocks: const [], links: const []);

  Article copyWith({
    String? title,
    List<String>? paragraphs,
    ArticleDisplay? display,
    DateTime? lastReadAt,
    double? position,
    double? progress,
    ArticleStatus? status,
    bool? hiddenFromContinue,
    bool? hasBeenRead,
    int? openCount,
    List<ContentBlock>? blocks,
    List<TextLink>? links,
  }) {
    return Article(
      id: id,
      url: url,
      title: title ?? this.title,
      domain: domain,
      paragraphs: paragraphs ?? this.paragraphs,
      display: display ?? this.display,
      isSample: isSample,
      firstOpenedAt: firstOpenedAt,
      lastReadAt: lastReadAt ?? this.lastReadAt,
      position: position ?? this.position,
      progress: progress ?? this.progress,
      status: status ?? this.status,
      hiddenFromContinue: hiddenFromContinue ?? this.hiddenFromContinue,
      hasBeenRead: hasBeenRead ?? this.hasBeenRead,
      origin: origin,
      openCount: openCount ?? this.openCount,
      blocks: blocks ?? this.blocks,
      links: links ?? this.links,
    );
  }
}

/// Một câu gốc của mục đã lưu (YC-4.2).
class SourceSentence {
  const SourceSentence({
    required this.id,
    required this.surface,
    required this.sentence,
    required this.sense,
    required this.savedAt,
    this.articleId,
    this.articleTitle,
    this.articleUrl,
  });

  final String id;

  /// Từ như xuất hiện trong bài ("ran").
  final String surface;

  /// Câu chứa từ. Trống khi lưu một từ lẻ từ menu chọn chữ (YC-4.8).
  final String sentence;

  /// Chữ của nghĩa đã chọn lúc lưu — giữ chữ để không mất khi gói từ điển đổi.
  final String sense;
  final String? articleId;
  final String? articleTitle;
  final String? articleUrl;
  final DateTime savedAt;

  bool get hasSource => articleUrl != null && articleUrl!.isNotEmpty;

  SourceSentence copyWith({String? sentence, String? sense}) {
    return SourceSentence(
      id: id,
      surface: surface,
      sentence: sentence ?? this.sentence,
      sense: sense ?? this.sense,
      savedAt: savedAt,
      articleId: articleId,
      articleTitle: articleTitle,
      articleUrl: articleUrl,
    );
  }
}

/// Lịch Gặp lại của một mục (YC-5.1, YC-5.7).
class ReviewSchedule {
  const ReviewSchedule({
    required this.dueAt,
    this.step = 0,
    this.rememberedCount = 0,
    this.forgotCount = 0,
    this.streak = 0,
    this.lastIntervalDays = 0,
  });

  /// Thời điểm đến hạn tiếp theo.
  final DateTime dueAt;

  /// Bậc trên thang khoảng cách: 0 = chưa ôn lần nào.
  final int step;
  final int rememberedCount;
  final int forgotCount;

  /// Số lần "Nhớ" liên tiếp gần nhất (RV-02 "đã nhớ 3 lần liền").
  final int streak;

  /// Khoảng cách vừa dùng để tính [dueAt], tính theo ngày.
  final int lastIntervalDays;

  bool isDue(DateTime now) => !dueAt.isAfter(now);
}

/// Một mục trong Sổ từ: một từ gốc hoặc một cụm từ (YC-4.10).
class SavedItem {
  const SavedItem({
    required this.id,
    required this.lemma,
    required this.createdAt,
    required this.sentences,
    required this.review,
    this.isPhrase = false,
    this.ipa = '',
    this.partOfSpeech = '',
    this.dictionaryExample = '',
  });

  final String id;
  final String lemma;
  final bool isPhrase;
  final String ipa;
  final String partOfSpeech;

  /// Ví dụ từ điển — dùng khi mục không có câu gốc (YC-4.8).
  final String dictionaryExample;
  final DateTime createdAt;
  final List<SourceSentence> sentences;
  final ReviewSchedule review;

  /// Câu gốc mới nhất — dùng cho dòng phụ ở Sổ từ (VocabRow).
  SourceSentence? get latestSentence => sentences.isEmpty
      ? null
      : sentences.reduce((a, b) => a.savedAt.isAfter(b.savedAt) ? a : b);

  /// Thời điểm lưu gần nhất — dùng để sắp xếp "Mới nhất".
  DateTime get lastSavedAt => latestSentence?.savedAt ?? createdAt;

  SavedItem copyWith({
    List<SourceSentence>? sentences,
    ReviewSchedule? review,
  }) {
    return SavedItem(
      id: id,
      lemma: lemma,
      isPhrase: isPhrase,
      ipa: ipa,
      partOfSpeech: partOfSpeech,
      dictionaryExample: dictionaryExample,
      createdAt: createdAt,
      sentences: sentences ?? this.sentences,
      review: review ?? this.review,
    );
  }
}

/// Một lần chấm thẻ — lịch sử chấm thẻ (YC-5.7, §5.3).
class ReviewLogEntry {
  const ReviewLogEntry({
    required this.id,
    required this.itemId,
    required this.cardType,
    required this.remembered,
    required this.at,
    this.undone = false,
  });

  final String id;
  final String itemId;
  final CardType cardType;
  final bool remembered;
  final DateTime at;
  final bool undone;

  ReviewLogEntry markUndone() => ReviewLogEntry(
        id: id,
        itemId: itemId,
        cardType: cardType,
        remembered: remembered,
        at: at,
        undone: true,
      );
}

/// Bản ghi đồng ý (YC-6.3): lựa chọn, thời điểm, phiên bản chính sách.
class ConsentRecord {
  const ConsentRecord({
    required this.granted,
    required this.at,
    required this.policyVersion,
  });

  final bool granted;
  final DateTime at;
  final String policyVersion;
}

/// Tùy chỉnh hiển thị của màn đọc (RD-03).
class ReaderDisplay {
  const ReaderDisplay({
    this.fontSize = defaultFontSize,
    this.font = ReaderFont.serif,
    this.background = ReaderBackground.system,
  });

  /// Sáu nấc 16–24 (Hệ thống thiết kế, RD-03).
  static const List<double> fontSizes = [16, 18, 19, 20, 22, 24];
  static const double defaultFontSize = 18;

  final double fontSize;
  final ReaderFont font;
  final ReaderBackground background;

  ReaderDisplay copyWith({
    double? fontSize,
    ReaderFont? font,
    ReaderBackground? background,
  }) {
    return ReaderDisplay(
      fontSize: fontSize ?? this.fontSize,
      font: font ?? this.font,
      background: background ?? this.background,
    );
  }
}

/// Cài đặt và các cờ một lần của ứng dụng.
class AppSettings {
  const AppSettings({
    required this.installId,
    this.consent,
    this.consentWithdrawnAt,
    this.onboardingDone = false,
    this.coachMarkSeen = false,
    this.hasOpenedOwnArticle = false,
    this.quickOpen = QuickOpenMode.fab,
    this.display = const ReaderDisplay(),
    this.cardType = CardType.bySentence,
    this.vocabSort = VocabSort.newest,
    this.lastOpenedAt,
    this.previousOpenedAt,
    this.resumeArticleId,
    this.resumeAt,
  });

  /// Mã cài đặt ngẫu nhiên, đổi khi xóa toàn bộ dữ liệu (YC-6.5, #88).
  final String installId;
  final ConsentRecord? consent;
  final DateTime? consentWithdrawnAt;
  final bool onboardingDone;
  final bool coachMarkSeen;

  /// Đã tự mở một bài (không tính bài mẫu) — nút nổi thu chữ (#61).
  final bool hasOpenedOwnArticle;
  final QuickOpenMode quickOpen;
  final ReaderDisplay display;
  final CardType cardType;
  final VocabSort vocabSort;

  /// Lần mở ứng dụng này và lần trước — để đón người quay lại (YC-8.10).
  final DateTime? lastOpenedAt;
  final DateTime? previousOpenedAt;

  /// Bài đang đọc khi người dùng rời màn đọc mà không bấm quay lại, và thời
  /// điểm rời — để mở thẳng bài nếu quay lại trong 30 phút (YC-8.8).
  final String? resumeArticleId;
  final DateTime? resumeAt;

  bool get hasConsent => consent?.granted ?? false;

  /// Lần mở này cách lần trước từ 3 ngày trở lên (YC-5.9, YC-8.10).
  bool get isReturningAfterAway {
    final last = lastOpenedAt;
    final previous = previousOpenedAt;
    if (last == null || previous == null) {
      return false;
    }

    return last.difference(previous) >= const Duration(days: 3);
  }

  AppSettings copyWith({
    String? installId,
    ConsentRecord? consent,
    bool clearConsent = false,
    DateTime? consentWithdrawnAt,
    bool? onboardingDone,
    bool? coachMarkSeen,
    bool? hasOpenedOwnArticle,
    QuickOpenMode? quickOpen,
    ReaderDisplay? display,
    CardType? cardType,
    VocabSort? vocabSort,
    DateTime? lastOpenedAt,
    DateTime? previousOpenedAt,
    String? resumeArticleId,
    DateTime? resumeAt,
    bool clearResume = false,
  }) {
    return AppSettings(
      installId: installId ?? this.installId,
      consent: clearConsent ? null : (consent ?? this.consent),
      consentWithdrawnAt: consentWithdrawnAt ?? this.consentWithdrawnAt,
      onboardingDone: onboardingDone ?? this.onboardingDone,
      coachMarkSeen: coachMarkSeen ?? this.coachMarkSeen,
      hasOpenedOwnArticle: hasOpenedOwnArticle ?? this.hasOpenedOwnArticle,
      quickOpen: quickOpen ?? this.quickOpen,
      display: display ?? this.display,
      cardType: cardType ?? this.cardType,
      vocabSort: vocabSort ?? this.vocabSort,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
      previousOpenedAt: previousOpenedAt ?? this.previousOpenedAt,
      resumeArticleId:
          clearResume ? null : (resumeArticleId ?? this.resumeArticleId),
      resumeAt: clearResume ? null : (resumeAt ?? this.resumeAt),
    );
  }
}

/// Một mục trong gói từ điển.
class DictionaryEntry {
  const DictionaryEntry({
    required this.lemma,
    required this.senses,
    this.ipa = '',
    this.partOfSpeech = '',
    this.example = '',
    this.isPhrase = false,
    this.senseDetails = const [],
  });

  final String lemma;
  final String ipa;
  final String partOfSpeech;

  /// Các nghĩa tiếng Việt; nghĩa đầu là nghĩa chọn sẵn (YC-2.1).
  final List<String> senses;
  final String example;
  final bool isPhrase;

  /// Nghĩa có cấu trúc (từ loại, nhãn, ví dụ) theo thứ tự của từ điển — để
  /// xếp nghĩa theo câu đang đọc. Trống khi gói không có dữ liệu này.
  final List<DictionarySense> senseDetails;
}

/// Một nghĩa của từ trong từ điển, kèm từ loại và ví dụ.
class DictionarySense {
  const DictionarySense({
    required this.pos,
    required this.text,
    this.tags = const [],
    this.examples = const [],
  });

  /// noun, verb, adjective… — rỗng khi từ điển không ghi.
  final String pos;

  /// Nghĩa tiếng Việt.
  final String text;

  /// Nhãn đứng đầu nghĩa trong từ điển: lĩnh vực ("thương nghiệp"), mức dùng
  /// ("từ lóng", "từ cổ")…
  final List<String> tags;
  final List<SenseExample> examples;
}

class SenseExample {
  const SenseExample(this.en, this.vi);

  final String en;
  final String vi;
}

/// Loại dạng biến đổi của từ (YC-2.2).
enum WordForm {
  base,
  past,
  pastParticiple,
  plural,
  ing,
  thirdPerson,
  comparative,
  superlative,
}

/// Kết quả tra một từ hoặc một cụm.
class LookupResult {
  const LookupResult({
    required this.surface,
    this.entry,
    this.form = WordForm.base,
  });

  /// Chữ người dùng chạm, đã chuẩn hóa nhẹ (bỏ dấu câu dính kèm).
  final String surface;
  final DictionaryEntry? entry;

  /// Dạng của [surface] so với từ gốc của [entry].
  final WordForm form;

  bool get found => entry != null;

  /// Có thể là tên riêng: viết hoa chữ đầu và không có trong từ điển (YC-2.13).
  bool get mayBeProperNoun =>
      !found &&
      surface.isNotEmpty &&
      surface[0].toUpperCase() == surface[0] &&
      surface[0].toLowerCase() != surface[0];
}
