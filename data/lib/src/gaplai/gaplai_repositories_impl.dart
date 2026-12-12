import 'dart:async';
import 'dart:convert';

import 'package:domain/domain.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gaplai_json.dart';
import 'gaplai_local_store.dart';

/// Sổ từ, lịch Gặp lại, lịch sử chấm thẻ và lịch sử tra.
@LazySingleton(as: LearningRepository)
class LearningRepositoryImpl implements LearningRepository {
  LearningRepositoryImpl(this._store) : _clock = DateTime.now;

  /// Dùng trong kiểm thử để cố định thời gian.
  LearningRepositoryImpl.withClock(this._store, this._clock);

  final GaplaiLocalStore _store;
  final DateTime Function() _clock;
  final ReviewScheduler _scheduler = const ReviewScheduler();

  @override
  List<SavedItem> get items => List.unmodifiable(_store.items);

  @override
  Stream<List<SavedItem>> watchItems() async* {
    yield items;
    yield* _store.itemsStream;
  }

  @override
  SavedItem? itemById(String id) {
    for (final item in _store.items) {
      if (item.id == id) {
        return item;
      }
    }

    return null;
  }

  @override
  SavedItem? itemByLemma(String lemma) {
    final key = lemma.toLowerCase();
    for (final item in _store.items) {
      if (item.lemma.toLowerCase() == key) {
        return item;
      }
    }

    return null;
  }

  int _indexOf(String id) => _store.items.indexWhere((e) => e.id == id);

  @override
  Future<SaveOutcome> save({
    required DictionaryEntry entry,
    required String surface,
    required String sentence,
    required String sense,
    String? articleId,
    String? articleTitle,
    String? articleUrl,
  }) async {
    final now = _clock();
    final newSentence = SourceSentence(
      id: GaplaiLocalStore.newId(),
      surface: surface,
      sentence: sentence.trim(),
      sense: sense,
      articleId: articleId,
      articleTitle: articleTitle,
      articleUrl: articleUrl,
      savedAt: now,
    );

    final existing = itemByLemma(entry.lemma);
    if (existing == null) {
      _store.items.add(SavedItem(
        id: GaplaiLocalStore.newId(),
        lemma: entry.lemma,
        isPhrase: entry.isPhrase,
        ipa: entry.ipa,
        partOfSpeech: entry.partOfSpeech,
        dictionaryExample: entry.example,
        createdAt: now,
        sentences: [newSentence],
        review: _scheduler.initial(now),
      ));
      await _store.commit(items: true, articles: true);

      return SaveOutcome.newItem;
    }

    // YC-4.5: đúng câu đó đã có thì không tạo bản trùng.
    final duplicate = existing.sentences.any(
      (s) =>
          s.sentence.trim() == newSentence.sentence && s.articleId == articleId,
    );
    if (duplicate) {
      return SaveOutcome.alreadySaved;
    }

    // YC-4.4: dạng khác của từ gốc đã có thì thêm câu vào mục đó.
    _store.items[_indexOf(existing.id)] = existing.copyWith(
      sentences: [...existing.sentences, newSentence],
    );
    await _store.commit(items: true, articles: true);

    return SaveOutcome.addedSentence;
  }

  @override
  Future<void> unsave({required String lemma, required String sentence}) async {
    final existing = itemByLemma(lemma);
    if (existing == null) {
      return;
    }

    final remaining = existing.sentences
        .where((s) => s.sentence.trim() != sentence.trim())
        .toList();
    if (remaining.isEmpty) {
      _store.items.removeWhere((e) => e.id == existing.id);
    } else {
      _store.items[_indexOf(existing.id)] =
          existing.copyWith(sentences: remaining);
    }
    await _store.commit(items: true, articles: true);
  }

  @override
  Future<void> deleteItem(String itemId) async {
    _store.items.removeWhere((e) => e.id == itemId);
    await _store.commit(items: true, articles: true);
  }

  @override
  Future<void> deleteSentence(String itemId, String sentenceId) async {
    final item = itemById(itemId);
    if (item == null) {
      return;
    }

    final remaining = item.sentences.where((s) => s.id != sentenceId).toList();
    _store.items[_indexOf(itemId)] = item.copyWith(sentences: remaining);
    await _store.commit(items: true, articles: true);
  }

  @override
  Future<void> updateSentence(
    String itemId,
    String sentenceId,
    String sentence,
  ) async {
    final item = itemById(itemId);
    if (item == null) {
      return;
    }

    _store.items[_indexOf(itemId)] = item.copyWith(
      sentences: [
        for (final s in item.sentences)
          s.id == sentenceId ? s.copyWith(sentence: sentence.trim()) : s,
      ],
    );
    await _store.commit(items: true);
  }

  @override
  Future<void> restoreItem(SavedItem item) async {
    final index = _indexOf(item.id);
    if (index >= 0) {
      _store.items[index] = item;
    } else {
      _store.items.add(item);
    }
    await _store.commit(items: true, articles: true);
  }

  @override
  Future<void> recordGrade({
    required String itemId,
    required ReviewSchedule next,
    required bool remembered,
    required CardType cardType,
    required DateTime at,
  }) async {
    final item = itemById(itemId);
    if (item == null) {
      return;
    }

    _store.items[_indexOf(itemId)] = item.copyWith(review: next);
    _store.reviewLog.add(ReviewLogEntry(
      id: GaplaiLocalStore.newId(),
      itemId: itemId,
      cardType: cardType,
      remembered: remembered,
      at: at,
    ));
    await _store.commit(items: true);
  }

  @override
  Future<void> undoGrade({
    required String itemId,
    required ReviewSchedule previous,
  }) async {
    final item = itemById(itemId);
    if (item != null) {
      _store.items[_indexOf(itemId)] = item.copyWith(review: previous);
    }
    // Bản ghi chấm được giữ lại, đánh dấu đã hoàn tác (§5.3).
    for (var i = _store.reviewLog.length - 1; i >= 0; i--) {
      final entry = _store.reviewLog[i];
      if (entry.itemId == itemId && !entry.undone) {
        _store.reviewLog[i] = entry.markUndone();
        break;
      }
    }
    await _store.commit(items: true);
  }

  @override
  List<ReviewLogEntry> get reviewLog => List.unmodifiable(_store.reviewLog);

  @override
  Future<void> recordLookup({
    required String surface,
    required String lemma,
    required bool found,
    String? articleId,
  }) async {
    _store.lookups.add({
      'id': GaplaiLocalStore.newId(),
      'surface': surface,
      'lemma': lemma,
      'found': found,
      'articleId': articleId,
      'at': _clock().toIso8601String(),
    });
    _store.enforceLimits();
    _store.commitLater();
  }

  @override
  int get lookupCount => _store.lookups.length;
}

/// Lịch sử đọc và bài lưu tạm.
@LazySingleton(as: ArticleRepository)
class ArticleRepositoryImpl implements ArticleRepository {
  ArticleRepositoryImpl(this._store);

  final GaplaiLocalStore _store;

  /// Từ 90% coi như đã đọc xong (YC-10.3, đề xuất).
  static const double doneThreshold = 0.9;

  @override
  List<Article> get articles {
    final sorted = List.of(_store.articles)
      ..sort((a, b) => b.lastReadAt.compareTo(a.lastReadAt));

    return List.unmodifiable(sorted);
  }

  @override
  Stream<List<Article>> watchArticles() async* {
    yield articles;
    yield* _store.articlesStream.map((_) => articles);
  }

  @override
  Article? byId(String id) {
    for (final a in _store.articles) {
      if (a.id == id) {
        return a;
      }
    }

    return null;
  }

  int _indexOf(String id) => _store.articles.indexWhere((a) => a.id == id);

  @override
  Future<Article> open(Article article) async {
    final index = _indexOf(article.id);
    final Article result;
    if (index >= 0) {
      // YC-10.4: không tạo bản ghi mới; mở lại đúng vị trí. Mở lại từ Lịch sử
      // đưa bài trở lại thẻ Đọc tiếp (YC-8.9).
      final old = _store.articles[index];
      final content = article.hasContent ? article : old;
      result = old.copyWith(
        title: article.title.isNotEmpty ? article.title : old.title,
        paragraphs: content.paragraphs,
        blocks: content.blocks,
        links: content.links,
        display: article.display,
        lastReadAt: article.lastReadAt,
        hiddenFromContinue: false,
        openCount: old.openCount + 1,
      );
      _store.articles[index] = result;
    } else {
      result = article.copyWith(openCount: article.openCount + 1);
      _store.articles.add(result);
    }
    _store.enforceLimits();
    await _store.commit(articles: true);

    return result;
  }

  @override
  Future<Article> saveContent(Article article) async {
    final index = _indexOf(article.id);
    final Article result;
    if (index >= 0) {
      // Tải lại bài đã bị bỏ phần chữ (YC-10.6): giữ vị trí, tiến độ, trạng
      // thái và số lần mở; chỉ thay phần chữ và cách hiển thị.
      final old = _store.articles[index];
      result = old.copyWith(
        title: article.title.isNotEmpty ? article.title : old.title,
        paragraphs: article.paragraphs,
        blocks: article.blocks,
        links: article.links,
        display: article.display,
        lastReadAt: article.lastReadAt,
      );
      _store.articles[index] = result;
    } else {
      result = article;
      _store.articles.add(result);
    }
    _store.enforceLimits();
    await _store.commit(articles: true);

    return byId(article.id) ?? result;
  }

  @override
  Future<bool> updateProgress(
    String id, {
    required double position,
    required double farthest,
  }) async {
    final index = _indexOf(id);
    if (index < 0) {
      return false;
    }

    final old = _store.articles[index];
    final progress = farthest > old.progress ? farthest : old.progress;
    final reachedEnd = progress >= doneThreshold;
    final becameDone = reachedEnd &&
        old.progress < doneThreshold &&
        old.status != ArticleStatus.done;
    _store.articles[index] = old.copyWith(
      position: position.clamp(0.0, 1.0),
      progress: progress.clamp(0.0, 1.0),
      hasBeenRead: old.hasBeenRead || position > 0,
      // YC-10.3: đọc tới 90% thì chuyển sang "Đã đọc xong". Bài đã được người
      // dùng đưa về "Đang đọc" không tự chuyển lại cho tới khi đọc tiếp.
      status: becameDone ? ArticleStatus.done : old.status,
    );
    _store.commitLater(articles: true);

    return becameDone;
  }

  @override
  Future<void> setStatus(String id, ArticleStatus status) async {
    final index = _indexOf(id);
    if (index < 0) {
      return;
    }

    final old = _store.articles[index];
    _store.articles[index] = old.copyWith(
      status: status,
      // Về lại "Đang đọc" thì tiến độ dưới ngưỡng, để không tự xong ngay.
      progress: status == ArticleStatus.reading && old.progress >= doneThreshold
          ? old.position.clamp(0.0, doneThreshold - 0.01)
          : null,
    );
    await _store.commit(articles: true);
  }

  @override
  Future<void> setHiddenFromContinue(String id, {required bool hidden}) async {
    final index = _indexOf(id);
    if (index < 0) {
      return;
    }

    _store.articles[index] =
        _store.articles[index].copyWith(hiddenFromContinue: hidden);
    await _store.commit(articles: true);
  }

  @override
  Future<void> delete(String id) async {
    _store.articles.removeWhere((a) => a.id == id);
    await _store.commit(articles: true);
  }

  @override
  Future<void> deleteAll() async {
    _store.articles.clear();
    await _store.commit(articles: true);
  }

  @override
  Future<void> purgeLookups(Set<String> articleIds) async {
    // YC-2.12: bản ghi tra gắn với bài bị xóa đi theo; mục đã lưu vẫn giữ.
    // Bài đã được Hoàn tác (có lại trong lịch sử) thì giữ bản ghi tra.
    final present = _store.articles.map((a) => a.id).toSet();
    _store.lookups.removeWhere(
      (l) =>
          articleIds.contains(l['articleId']) &&
          !present.contains(l['articleId']),
    );
    await _store.flush();
  }

  @override
  Future<void> restore(List<Article> articles) async {
    for (final article in articles) {
      if (_indexOf(article.id) < 0) {
        _store.articles.add(article);
      }
    }
    await _store.commit(articles: true);
  }

  @override
  Article? continueCandidate(DateTime now) =>
      HomeSummary.continueCandidate(_store.articles, now);
}

/// Cài đặt, đồng ý và các cờ một lần — lưu trong SharedPreferences.
@LazySingleton(as: SettingsRepository)
class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._prefs) : _current = _read(_prefs);

  static const String key = 'gaplai_settings_v1';

  final SharedPreferences _prefs;
  final _controller = StreamController<AppSettings>.broadcast();
  AppSettings _current;

  static AppSettings _read(SharedPreferences prefs) {
    final raw = prefs.getString(key);
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          return GaplaiJson.settingsFrom(
            decoded.cast<String, Object?>(),
            fallbackInstallId: GaplaiLocalStore.newId(),
          );
        }
      } on FormatException {
        // Bản ghi hỏng: dùng mặc định bên dưới.
      }
    }

    return AppSettings(installId: GaplaiLocalStore.newId());
  }

  @override
  AppSettings get current => _current;

  @override
  Stream<AppSettings> watch() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  Future<void> update(AppSettings Function(AppSettings current) change) async {
    _current = change(_current);
    _controller.add(_current);
    await _prefs.setString(key, jsonEncode(GaplaiJson.settings(_current)));
  }

  @override
  Future<void> recordAppOpen(DateTime now) => update(
        (s) => s.copyWith(
          previousOpenedAt: s.lastOpenedAt ?? now,
          lastOpenedAt: now,
        ),
      );
}

/// Xóa toàn bộ dữ liệu trên máy (YC-6.5, #88).
@LazySingleton(as: DataResetRepository)
class DataResetRepositoryImpl implements DataResetRepository {
  DataResetRepositoryImpl(this._store, this._settings);

  final GaplaiLocalStore _store;
  final SettingsRepository _settings;

  @override
  Future<void> wipeAll() async {
    final now = DateTime.now();
    await _store.wipe(now);
    // Như mới cài nhưng giữ lựa chọn đồng ý (không hỏi lại, YC-7.7); mã cài
    // đặt mới để sự kiện sau không nối với trước. Về "Hôm nay của người mới"
    // (DL-01) nên gợi ý tại chỗ và nút nổi có chữ quay lại.
    await _settings.update(
      (s) => AppSettings(
        installId: GaplaiLocalStore.newId(),
        consent: s.consent,
        consentWithdrawnAt: s.consentWithdrawnAt,
        onboardingDone: s.onboardingDone,
        quickOpen: s.quickOpen,
        display: s.display,
        cardType: s.cardType,
        vocabSort: s.vocabSort,
        lastOpenedAt: s.lastOpenedAt,
        previousOpenedAt: s.lastOpenedAt,
      ),
    );
  }
}
