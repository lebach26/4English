import '../entity/gaplai_entities.dart';
import '../repository/gaplai_repositories.dart';

/// Cách bài được mở — thuộc tính `method` của `article_opened`
/// (events.json, YC-9, #86).
///
/// Lần mở đầu (open_index = 1): bài vào ứng dụng bằng cách nào. Lần mở sau:
/// người dùng chạm ở đâu.
enum OpenMethod {
  share('share'),
  pasteLink('paste_link'),
  sample('sample'),
  continueCard('continue_card'),
  autoResume('auto_resume'),
  history('history'),
  vocabEntry('vocab_entry'),
  reviewEnd('review_end');

  const OpenMethod(this.wire);

  final String wire;

  static OpenMethod? fromWire(String? value) {
    for (final m in values) {
      if (m.wire == value) {
        return m;
      }
    }

    return null;
  }
}

/// Nơi bắt đầu lượt Gặp lại — thuộc tính `source` của `review_started`.
enum ReviewStartSource {
  home('home'),
  finishBlock('finish_block'),
  nextRound('next_round');

  const ReviewStartSource(this.wire);

  final String wire;

  static ReviewStartSource fromWire(String value) =>
      values.firstWhere((s) => s.wire == value, orElse: () => home);
}

/// Một sự kiện sử dụng — requirements YC-9, đặc tả `events.json` (#81).
///
/// Chỉ dựng được qua các factory dưới đây, nên mọi tên và giá trị đều nằm
/// trong đặc tả: "ứng dụng PHẢI bỏ mọi sự kiện hay giá trị không có trong đặc
/// tả" (YC-9.2). Không thuộc tính nào là chữ tự do — sự kiện không bao giờ
/// chứa nội dung bài, câu, từ hay link (YC-6.7).
class AnalyticsEvent {
  const AnalyticsEvent._(this.name, this.properties);

  final String name;

  /// Giá trị chỉ là chuỗi trong danh sách cho phép, số nguyên có giới hạn hoặc
  /// bool.
  final Map<String, Object> properties;

  /// Lần mở đầu tiên. Ứng dụng ghi thời điểm trên máy; chỉ gửi nếu người dùng
  /// chọn Đồng ý ở OB-01 (YC-9.1, #87).
  static const AnalyticsEvent firstOpen = AnalyticsEvent._('first_open', {});

  /// Đồng ý ở OB-01 hoặc bật lại ở ST-02. Rút đồng ý: không gửi gì (#85).
  static const AnalyticsEvent consentGranted =
      AnalyticsEvent._('consent_changed', {'state': 'granted'});

  factory AnalyticsEvent.articleOpened({
    required OpenMethod method,
    required ArticleDisplay display,
    required int openIndex,
  }) =>
      AnalyticsEvent._('article_opened', {
        'method': method.wire,
        'display': _display(display),
        'open_index': openIndex <= 1
            ? '1'
            : openIndex == 2
                ? '2'
                : '3+',
      });

  /// [progress] 0–1, làm tròn xuống theo nấc 10%.
  factory AnalyticsEvent.continueDismissed({required double progress}) {
    final bucket = (progress.clamp(0.0, 0.99) * 10).floor() * 10;

    return AnalyticsEvent._('continue_dismissed', {
      'progress_bucket': '$bucket',
    });
  }

  factory AnalyticsEvent.articleFinished({
    required ArticleDisplay display,
    required bool markedDone,
  }) =>
      AnalyticsEvent._('article_finished', {
        'display': _display(display),
        'how': markedDone ? 'marked_done' : 'reached_end',
      });

  factory AnalyticsEvent.wordLookedUp({
    required bool inDictionary,
    required bool fromProcessText,
    required bool highlighted,
    required bool isPhrase,
  }) =>
      AnalyticsEvent._('word_looked_up', {
        'in_dictionary': inDictionary,
        'source': fromProcessText ? 'process_text' : 'in_article',
        // Luôn false ở trang gốc và menu chọn chữ (events.json).
        'highlighted': highlighted && !fromProcessText,
        'kind': isPhrase ? 'phrase' : 'word',
      });

  factory AnalyticsEvent.sentenceTranslated({TranslationFailure? failure}) =>
      AnalyticsEvent._('sentence_translated', {
        'result': failure == null ? 'success' : 'error',
        if (failure != null)
          'error_type': failure == TranslationFailure.offlineNoModel
              ? 'offline_no_model'
              : 'translate_failed',
      });

  factory AnalyticsEvent.itemSaved({
    required bool newItem,
    required bool isPhrase,
    required bool senseChanged,
  }) =>
      AnalyticsEvent._('item_saved', {
        'save_type': newItem ? 'new_item' : 'add_sentence',
        'kind': isPhrase ? 'phrase' : 'word',
        'sense': senseChanged ? 'changed' : 'default',
      });

  factory AnalyticsEvent.reviewStarted({
    required int cardCount,
    required ReviewStartSource source,
    required bool returning,
  }) =>
      AnalyticsEvent._('review_started', {
        'card_count': cardCount.clamp(1, 20),
        'source': source.wire,
        'returning': returning,
      });

  factory AnalyticsEvent.cardAnswered({
    required CardType cardType,
    required bool remembered,
  }) =>
      AnalyticsEvent._('card_answered', {
        'card_type': _cardType(cardType),
        'result': remembered ? 'remembered' : 'forgot',
      });

  factory AnalyticsEvent.cardUndone({required CardType cardType}) =>
      AnalyticsEvent._('card_undone', {'card_type': _cardType(cardType)});

  factory AnalyticsEvent.reviewCompleted({
    required int reviewed,
    required int remembered,
  }) =>
      AnalyticsEvent._('review_completed', {
        'cards_reviewed': reviewed.clamp(1, 20),
        'cards_remembered': remembered.clamp(0, 20),
      });

  /// Gói âm thanh (§5.2) chưa có nên Bản 0 hiện chỉ dùng giọng của máy.
  factory AnalyticsEvent.audioPlayed({bool fromPack = false}) =>
      AnalyticsEvent._('audio_played', {
        'audio_source': fromPack ? 'pack' : 'device_tts',
      });

  static const AnalyticsEvent vocabExported =
      AnalyticsEvent._('vocab_exported', {});

  static String _display(ArticleDisplay d) =>
      d == ArticleDisplay.reader ? 'reader' : 'original';

  static String _cardType(CardType t) =>
      t == CardType.bySentence ? 'sentence' : 'word';
}

/// Gửi sự kiện sử dụng — requirements YC-9, YC-6.
///
/// Quy tắc (events.json):
/// - Chỉ gửi khi người dùng đã đồng ý (YC-9.1).
/// - Mất mạng thì giữ trong hàng đợi trên máy, gửi khi có mạng, giữ thời điểm
///   gốc (YC-9.3).
/// - Rút đồng ý: dừng gửi ngay và xóa hàng đợi (YC-6.4).
abstract class AnalyticsRepository {
  /// Ghi sự kiện; bỏ qua ngay nếu chưa đồng ý.
  Future<void> track(AnalyticsEvent event);

  /// Ghi thời điểm mở lần đầu trên máy (một lần mỗi bản cài).
  Future<void> recordFirstOpen(DateTime at);

  /// Người dùng đồng ý. [atOnboarding] = ở OB-01: gửi kèm `first_open` với
  /// thời điểm gốc, ngay sau `consent_changed`.
  Future<void> consentGranted({required bool atOnboarding});

  /// Không đồng ý ở OB-01: bản ghi `first_open` bị bỏ.
  Future<void> consentDeclinedAtOnboarding();

  /// Rút đồng ý: không gửi gì, xóa hàng đợi (#85, YC-6.4).
  Future<void> consentWithdrawn();

  /// Thử gửi hàng đợi (khi mở lại ứng dụng, có mạng lại).
  Future<void> flush();

  /// Số sự kiện đang chờ gửi — cho kiểm thử và chẩn đoán.
  int get pendingCount;
}
