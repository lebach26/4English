import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../model/local_vocabulary_data.dart';

/// Đọc bộ từ điển ~3000 từ từ DB SQLCipher mã hoá đóng gói trong app.
///
/// DB (`assets/data/vocab_encrypted.db`) được mã hoá bằng SQLCipher (AES-256).
/// Vì sqflite không mở được trực tiếp từ bundle, ta copy ra thư mục tài liệu
/// của app một lần, rồi mở bằng khoá.
///
/// LƯU Ý BẢO MẬT: khoá nằm trong app nên mã hoá chỉ nâng rào cản chống trích
/// xuất tức thời, không phải bảo mật tuyệt đối (giống mọi app bundle DB mã hoá).
@LazySingleton()
class VocabularyAssetDataSource {
  static const _assetPath = 'assets/data/vocab_encrypted.db';
  static const _localName = 'vocab_encrypted.db';

  /// Khoá giải mã SQLCipher. Khớp khoá dùng khi tạo DB (encrypt_db.sh).
  /// Tách khỏi code đọc dữ liệu để dễ thay/che giấu sau này.
  static const _dbKey = '4English_vocab_2024_secret_key';

  Database? _db;

  /// Lần mở đang chạy — nhiều lời gọi cùng lúc (chạm hai từ liền nhau ngay
  /// khi mở bài) dùng chung, không mở/chép DB hai lần.
  Future<Database>? _opening;

  Future<Database> _openDb() {
    final db = _db;
    if (db != null) {
      return Future.value(db);
    }

    return _opening ??= _doOpen().whenComplete(() => _opening = null);
  }

  /// Mở sẵn DB (gọi khi vào màn đọc) để lần chạm từ đầu tiên không phải chờ
  /// nạp asset và mở SQLCipher.
  Future<void> warmUp() => _openDb();

  Future<Database> _doOpen() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dbPath = '${docsDir.path}/$_localName';

    // Copy DB mã hoá từ asset ra ổ đĩa nếu chưa có HOẶC khác kích thước với
    // bản trong app — trước đây chỉ copy một lần nên cập nhật app không cập
    // nhật được từ điển.
    final file = File(dbPath);
    final bytes = await rootBundle.load(_assetPath);
    if (!file.existsSync() || file.lengthSync() != bytes.lengthInBytes) {
      await file.writeAsBytes(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        flush: true,
      );
    }

    _db = await openDatabase(dbPath, password: _dbKey, readOnly: true);
    return _db!;
  }

  LocalVocabularyData _rowToData(Map<String, Object?> row) {
    return LocalVocabularyData(
      word: row['word'] as String?,
      phonetic: row['phonetic'] as String?,
      audioUrl: row['audio_url'] as String?,
      partOfSpeech: row['part_of_speech'] as String?,
      definitionEn: row['definition_en'] as String?,
      meaning: row['meaning_vi'] as String?,
      example: row['example'] as String?,
      synonyms: row['synonyms'] as String?,
      verbForms: row['verb_forms'] as String?,
      topic: row['topic'] as String?,
      cefr: row['cefr'] as String?,
      imageUrl: row['image_url'] as String?,
      repetitions: 0,
      intervalDays: 0,
      easeFactor: 2.5,
      dueDateMillis: 0,
      isLearned: false,
    );
  }

  /// Một dòng từ điển theo đúng [word], hoặc `null`.
  ///
  /// So sánh bằng (BINARY) để dùng được chỉ mục `idx_vocab_word` (NFR-1:
  /// bảng tra trong 200 ms); `COLLATE NOCASE` sẽ quét toàn bảng. Người gọi
  /// truyền chữ thường — từ trong gói đều viết thường.
  Future<Map<String, Object?>?> findRow(String word) async {
    final db = await _openDb();
    final rows = await db.query(
      'vocabulary',
      columns: [
        'word', 'phonetic', 'part_of_speech', 'meaning_vi', 'example',
      ],
      where: 'word = ?',
      whereArgs: [word],
      limit: 1,
    );

    return rows.isEmpty ? null : rows.first;
  }

  /// Các dòng của nhiều từ trong MỘT truy vấn (`word IN (…)`, vẫn dùng chỉ
  /// mục) — tra một từ cần thử vài dạng gốc ("ran" → ran, run); gộp lại để
  /// chỉ một lượt đi về qua kênh plugin thay vì mỗi dạng một lượt.
  Future<Map<String, Map<String, Object?>>> findRows(
    List<String> words,
  ) async {
    if (words.isEmpty) {
      return const {};
    }
    final db = await _openDb();
    final rows = await db.query(
      'vocabulary',
      columns: [
        'word', 'phonetic', 'part_of_speech', 'meaning_vi', 'example',
      ],
      where: 'word IN (${List.filled(words.length, '?').join(',')})',
      whereArgs: words,
    );

    return {
      for (final r in rows)
        if (r['word'] is String) r['word']! as String: r,
    };
  }

  /// Kế hoạch truy vấn của câu tra (chỉ để đo hiệu năng): xác nhận
  /// `word IN (…)` dùng chỉ mục, không quét bảng.
  Future<List<Map<String, Object?>>> explainLookupPlan(int wordCount) async {
    final db = await _openDb();

    return db.rawQuery(
      'EXPLAIN QUERY PLAN SELECT word FROM vocabulary WHERE word IN '
      '(${List.filled(wordCount, '?').join(',')})',
      List.filled(wordCount, 'run'),
    );
  }

  /// Số từ trong DB nguồn (để so với số đã seed vào ObjectBox).
  Future<int> countSeedVocabularies() async {
    final db = await _openDb();
    final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM vocabulary');
    return (rows.first['c'] as int?) ?? 0;
  }

  /// Đọc toàn bộ từ vựng từ DB mã hoá (để seed vào ObjectBox).
  Future<List<LocalVocabularyData>> loadSeedVocabularies() async {
    final db = await _openDb();
    final rows = await db.query(
      'vocabulary',
      columns: [
        'word', 'phonetic', 'audio_url', 'part_of_speech', 'definition_en',
        'meaning_vi', 'example', 'synonyms', 'verb_forms', 'topic', 'cefr',
        'image_url',
      ],
      orderBy: 'word',
    );
    return rows.map(_rowToData).toList();
  }
}
