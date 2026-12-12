import 'package:domain/domain.dart';
import 'package:injectable/injectable.dart';

import '../repository/source/asset/vocabulary_asset_data_source.dart';
import 'dictionary_sense_source.dart';

/// Nguồn dòng từ điển — tách ra để kiểm thử không cần SQLCipher.
abstract class DictionaryRowSource {
  /// Các dòng của [words] trong một lượt truy vấn, theo từ.
  Future<Map<String, Map<String, Object?>>> findRows(List<String> words);

  Future<void> warmUp();
}

@LazySingleton(as: DictionaryRowSource)
class AssetDictionaryRowSource implements DictionaryRowSource {
  AssetDictionaryRowSource(this._source);

  final VocabularyAssetDataSource _source;

  @override
  Future<Map<String, Map<String, Object?>>> findRows(List<String> words) =>
      _source.findRows(words);

  @override
  Future<void> warmUp() => _source.warmUp();
}

/// Tra từ trong gói từ điển trên máy — requirements YC-2.1–2.6, 2.13.
///
/// Gói hiện tại (`assets/data/vocab_encrypted.db`) mỗi từ một dòng, các nghĩa
/// tiếng Việt cách nhau bằng dấu ";". Nguồn và giấy phép của gói còn chờ chốt
/// (requirements §5.1, P0-3) — lớp này chỉ phụ thuộc [DictionaryRowSource] để
/// thay gói mà không đổi giao diện.
@LazySingleton(as: DictionaryRepository)
class DictionaryRepositoryImpl implements DictionaryRepository {
  DictionaryRepositoryImpl(this._rows, [this._senses]);

  final DictionaryRowSource _rows;

  /// Nghĩa có cấu trúc (từ loại, ví dụ) để xếp nghĩa theo câu. Không có hoặc
  /// đọc lỗi thì tra từ vẫn chạy với nghĩa phẳng của gói hiện có.
  final DictionarySenseSource? _senses;
  final Lemmatizer _lemmatizer = const Lemmatizer();

  /// Bảng tra hiện tối đa từng này nghĩa — nhiều hơn khó quét bằng mắt.
  static const int maxSenses = 6;

  /// Số kết quả giữ trong bộ nhớ. Gói từ điển nằm trên máy nên không cần lưu
  /// lâu dài; 500 mục (vài trăm KB) phủ hết các từ một người tra trong nhiều
  /// bài.
  static const int cacheSize = 500;

  /// LRU theo thứ tự chèn. Giữ cả Future đang chạy: chạm cùng một từ hai lần
  /// liền (hoặc chạm xuống rồi nhấc lên) chỉ tra một lần.
  final _pending = <String, Future<LookupResult>>{};
  final _done = <String, LookupResult>{};

  @override
  Future<void> warmUp() async {
    final senses = _senses;
    await Future.wait([
      _rows.warmUp(),
      if (senses != null) senses.warmUp().catchError((Object _) {}),
    ]);
  }

  @override
  LookupResult? peek(String text) => _done[_key(text)];

  /// Khóa cache: chữ đã bỏ dấu câu ở hai đầu, GIỮ hoa thường (chữ hoa ảnh
  /// hưởng gợi ý "có thể là tên riêng").
  String _key(String text) => _stripEdgePunctuation(text.trim());

  @override
  Future<LookupResult> lookup(String text) {
    final key = _key(text);
    final hit = _pending.remove(key);
    if (hit != null) {
      // Đưa lên cuối (mới dùng nhất).
      _pending[key] = hit;
      final done = _done.remove(key);
      if (done != null) {
        _done[key] = done;
      }

      return hit;
    }

    final future = _lookupUncached(text);
    _pending[key] = future;
    future.then(
      (result) {
        if (identical(_pending[key], future)) {
          _done[key] = result;
        }
      },
      // Lỗi (DB chưa mở được…): không giữ trong cache để lần sau tra lại.
      onError: (Object _) {
        if (identical(_pending[key], future)) {
          _pending.remove(key);
        }
      },
    );
    while (_pending.length > cacheSize) {
      final oldest = _pending.keys.first;
      _pending.remove(oldest);
      _done.remove(oldest);
    }

    return future;
  }

  Future<LookupResult> _lookupUncached(String text) async {
    final surface = _stripEdgePunctuation(text.trim());
    final words = surface
        .split(RegExp(r'\s+'))
        .map(_lemmatizer.normalize)
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) {
      return LookupResult(surface: surface);
    }

    if (words.length > 1) {
      return _lookupPhrase(surface, words);
    }

    // Mọi dạng gốc khả dĩ trong MỘT truy vấn; chọn theo thứ tự ưu tiên của
    // bộ tìm từ gốc.
    final candidates = _lemmatizer.candidates(surface);
    final rows = await _query(
      candidates.map((c) => c.lemma).toSet().toList(),
    );
    for (final candidate in candidates) {
      final row = rows[candidate.lemma];
      if (row != null) {
        final entry = await _withSenses(_toEntry(row, isPhrase: false));

        return LookupResult(
          surface: surface,
          entry: entry,
          form: _refineForm(candidate.form, entry),
        );
      }
    }

    return LookupResult(surface: surface);
  }

  /// Cụm từ (YC-2.4): tra nguyên cụm, rồi thử từ đầu cụm ở dạng gốc
  /// ("rolled out" → "roll out").
  Future<LookupResult> _lookupPhrase(String surface, List<String> words) async {
    final tail = words.skip(1).join(' ');
    final phrases = <String>{
      for (final head in _lemmatizer.lemmasOf(words.first)) '$head $tail',
    }.toList();
    final rows = await _query(phrases);
    for (final phrase in phrases) {
      final row = rows[phrase];
      if (row != null) {
        return LookupResult(
          surface: surface,
          entry: await _withSenses(_toEntry(row, isPhrase: true)),
        );
      }
    }

    return LookupResult(surface: surface);
  }

  /// Mọi lỗi khi đọc gói từ điển (mở SQLCipher, tệp hỏng, bị khóa…) là
  /// "từ điển không mở được" — để giao diện nói đúng cách khắc phục.
  Future<Map<String, Map<String, Object?>>> _query(List<String> words) async {
    try {
      return await _rows.findRows(words);
    } catch (e) {
      throw DictionaryUnavailableException(e);
    }
  }

  Future<DictionaryEntry> _withSenses(DictionaryEntry entry) async {
    final source = _senses;
    if (source == null || entry.lemma.isEmpty) {
      return entry;
    }
    List<DictionarySense> details;
    try {
      details = await source.sensesOf(entry.lemma);
    } catch (_) {
      details = const [];
    }
    if (details.isEmpty) {
      return entry;
    }

    return DictionaryEntry(
      lemma: entry.lemma,
      ipa: entry.ipa,
      partOfSpeech: entry.partOfSpeech,
      senses: entry.senses,
      example: entry.example,
      isPhrase: entry.isPhrase,
      senseDetails: details,
    );
  }

  DictionaryEntry _toEntry(Map<String, Object?> row, {required bool isPhrase}) {
    final meaning = (row['meaning_vi'] as String?) ?? '';
    final senses = meaning
        .split(';')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .take(maxSenses)
        .toList();

    return DictionaryEntry(
      lemma: (row['word'] as String?) ?? '',
      ipa: (row['phonetic'] as String?) ?? '',
      partOfSpeech: (row['part_of_speech'] as String?) ?? '',
      senses: senses.isEmpty ? [meaning] : senses,
      example: (row['example'] as String?) ?? '',
      isPhrase: isPhrase,
    );
  }

  /// "-s" của động từ là ngôi thứ ba số ít, không phải số nhiều.
  WordForm _refineForm(WordForm form, DictionaryEntry entry) {
    if (form == WordForm.plural && entry.partOfSpeech == 'verb') {
      return WordForm.thirdPerson;
    }
    if (form == WordForm.past && entry.partOfSpeech != 'verb') {
      return WordForm.base;
    }

    return form;
  }

  String _stripEdgePunctuation(String s) => s.replaceAll(
        RegExp(r'''^[^A-Za-z0-9]+|[^A-Za-z0-9]+$'''),
        '',
      );
}
