import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

/// Dịch câu — requirements YC-3. Bọc quanh [SentenceTranslationEngine] (Bản
/// 0: ML Kit trên máy) những việc không phụ thuộc động cơ:
///
/// - Chuẩn hóa: gom khoảng trắng, bỏ chuỗi rỗng.
/// - Câu quá dài: chia theo câu thành các phần vừa sức động cơ, dịch lần lượt
///   rồi ghép — không cắt cụt câu.
/// - Cache LRU trong bộ nhớ (chỉ bản dịch THÀNH CÔNG): dịch lại câu vừa dịch,
///   hoặc tra từ khác trong cùng câu rồi bấm Dịch câu, có ngay. Khóa là câu đã
///   chuẩn hóa: động cơ hiện tại chỉ nhìn câu, nên cùng câu → cùng bản dịch.
///   Động cơ có ngữ cảnh sau này phải đưa ngữ cảnh vào khóa.
/// - Khử trùng: bấm nhiều lần khi lần đầu chưa xong chỉ dịch một lần.
/// - Hết giờ: động cơ treo không làm bảng tra treo (YC-3.5).
///
/// Không lưu lâu dài: bản dịch trên máy nhanh, và không giữ câu của bài lâu
/// hơn phần chữ lưu tạm (YC-1.10).
@LazySingleton(as: TranslationRepository)
class TranslationRepositoryImpl implements TranslationRepository {
  TranslationRepositoryImpl(this._engine) : _timeout = timeout;

  /// Đặt thời gian chờ khác — chỉ cho kiểm thử.
  @visibleForTesting
  TranslationRepositoryImpl.withTimeout(this._engine, this._timeout);

  final SentenceTranslationEngine _engine;
  final Duration _timeout;

  static const int cacheSize = 200;

  /// Phần dài nhất gửi động cơ một lần.
  static const int maxChunk = 600;

  /// Đầu vào dài hơn thế này không phải "một câu" (người dùng kéo chọn cả
  /// đoạn): từ chối thay vì dịch nửa vời.
  static const int maxInput = 4000;

  static const Duration timeout = Duration(seconds: 12);

  final _pending = <String, Future<TranslationResult>>{};
  final _done = <String, String>{};

  static String normalize(String text) =>
      text.replaceAll(RegExp(r'\s+'), ' ').trim();

  @override
  String? peek(String sentence) => _done[normalize(sentence)];

  @override
  Future<TranslationResult> translate(String sentence) {
    final key = normalize(sentence);
    if (key.isEmpty || key.length > maxInput) {
      return Future.value(
        const TranslationResult.failure(TranslationFailure.failed),
      );
    }
    final cached = _done.remove(key);
    if (cached != null) {
      _done[key] = cached;

      return Future.value(TranslationResult.success(cached));
    }
    final running = _pending[key];
    if (running != null) {
      return running;
    }

    // Thân khối, không dùng `=> _pending.remove(key)`: remove() trả về chính
    // Future này, và whenComplete sẽ chờ nó — tự chờ chính mình, treo mãi.
    final future = _translateChunks(key).whenComplete(() {
      _pending.remove(key);
    });
    _pending[key] = future;
    future.then((result) {
      final text = result.text;
      if (result.isSuccess && text != null && text.trim().isNotEmpty) {
        _done[key] = text;
        while (_done.length > cacheSize) {
          _done.remove(_done.keys.first);
        }
      }
    });

    return future;
  }

  Future<TranslationResult> _translateChunks(String text) async {
    final parts = chunk(text);
    final out = <String>[];
    for (final part in parts) {
      final TranslationResult result;
      try {
        result = await _engine.translate(part).timeout(_timeout);
      } on TimeoutException {
        return const TranslationResult.failure(TranslationFailure.failed);
      } catch (_) {
        return const TranslationResult.failure(TranslationFailure.failed);
      }
      final translated = result.text?.trim();
      if (!result.isSuccess || translated == null || translated.isEmpty) {
        // Rỗng là lỗi, không phải "bản dịch trống".
        return TranslationResult.failure(
          result.failure ?? TranslationFailure.failed,
        );
      }
      out.add(translated);
    }

    return TranslationResult.success(out.join(' '));
  }

  /// Chia [text] thành các phần ≤ [maxChunk] ký tự theo ranh giới câu, rồi
  /// theo dấu phẩy, cuối cùng theo khoảng trắng.
  static List<String> chunk(String text) {
    if (text.length <= maxChunk) {
      return [text];
    }
    final pieces = <String>[];
    var buffer = '';
    for (final unit in _units(text)) {
      if (buffer.isNotEmpty && buffer.length + 1 + unit.length > maxChunk) {
        pieces.add(buffer);
        buffer = '';
      }
      buffer = buffer.isEmpty ? unit : '$buffer $unit';
    }
    if (buffer.isNotEmpty) {
      pieces.add(buffer);
    }

    return pieces;
  }

  static Iterable<String> _units(String text) sync* {
    for (final sentence in text.split(RegExp(r'(?<=[.!?…])\s+'))) {
      if (sentence.length <= maxChunk) {
        yield sentence;
        continue;
      }
      for (final clause in sentence.split(RegExp(r'(?<=[,;:])\s+'))) {
        if (clause.length <= maxChunk) {
          yield clause;
          continue;
        }
        var line = '';
        for (final word in clause.split(' ')) {
          if (line.isNotEmpty && line.length + 1 + word.length > maxChunk) {
            yield line;
            line = '';
          }
          line = line.isEmpty ? word : '$line $word';
        }
        if (line.isNotEmpty) {
          yield line;
        }
      }
    }
  }
}
