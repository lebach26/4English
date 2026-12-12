import 'dart:async';
import 'dart:typed_data';

import 'package:domain/domain.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:injectable/injectable.dart';

import 'sense_codec.dart';

/// Nghĩa có cấu trúc của từ (từ loại, nhãn, ví dụ) — để xếp nghĩa theo câu.
abstract class DictionarySenseSource {
  /// Nghĩa của [lemma] (viết thường); rỗng khi không có. Ném lỗi khi tệp
  /// nghĩa không đọc được.
  Future<List<DictionarySense>> sensesOf(String lemma);

  Future<void> warmUp();
}

/// Đọc `assets/data/vocab_senses.bin` (dựng bằng `tool/build_senses.dart`).
///
/// - Nạp tệp (~4 MB) một lần, giữ trong bộ nhớ.
/// - Mỗi lần tra chỉ giải mã ngăn chứa từ đó; giữ [_bucketCacheSize] ngăn đã
///   giải mã gần nhất.
@LazySingleton(as: DictionarySenseSource)
class AssetSenseSource implements DictionarySenseSource {
  AssetSenseSource() : _load = _loadAsset;

  /// Nguồn từ byte có sẵn — cho kiểm thử, đo hiệu năng.
  AssetSenseSource.fromBytes(Uint8List bytes)
      : _load = (() => Future.value(bytes));

  static const String assetPath = 'assets/data/vocab_senses.bin';
  static const int _bucketCacheSize = 64;

  final Future<Uint8List> Function() _load;
  Future<Uint8List>? _file;
  final _buckets = <int, Map<String, Object?>>{};

  static Future<Uint8List> _loadAsset() async {
    final data = await rootBundle.load(assetPath);

    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  Future<Uint8List> _bytes() => _file ??= _load().catchError(
        (Object e) {
          // Không giữ lỗi: lần sau thử nạp lại.
          _file = null;
          throw e;
        },
      );

  @override
  Future<void> warmUp() => _bytes();

  @override
  Future<List<DictionarySense>> sensesOf(String lemma) async {
    final word = lemma.toLowerCase();
    final index = SenseCodec.bucketOf(word);
    var bucket = _buckets.remove(index);
    if (bucket == null) {
      bucket = SenseCodec.decodeBucket(await _bytes(), index);
      while (_buckets.length >= _bucketCacheSize) {
        _buckets.remove(_buckets.keys.first);
      }
    }
    _buckets[index] = bucket;

    return parse(bucket[word]);
  }

  /// JSON của một từ → danh sách nghĩa theo thứ tự từ điển.
  static List<DictionarySense> parse(Object? json) {
    if (json is! List) {
      return const [];
    }
    final out = <DictionarySense>[];
    for (final group in json) {
      if (group is! Map) {
        continue;
      }
      final pos = group['p'] as String? ?? '';
      for (final s in (group['s'] as List?) ?? const []) {
        if (s is! Map || s['v'] is! String) {
          continue;
        }
        out.add(DictionarySense(
          pos: pos,
          text: s['v'] as String,
          tags: [
            for (final t in (s['t'] as List?) ?? const [])
              if (t is String) t,
          ],
          examples: [
            for (final e in (s['e'] as List?) ?? const [])
              if (e is List && e.length == 2 && e[0] is String)
                SenseExample(e[0] as String, e[1] as String? ?? ''),
          ],
        ));
      }
    }

    return out;
  }
}
