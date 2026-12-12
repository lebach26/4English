import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

/// Định dạng tệp nghĩa có cấu trúc (`assets/data/vocab_senses.bin`).
///
/// Nghĩa của mỗi từ (theo từ loại, kèm ví dụ) nằm trong một trong
/// [bucketCount] ngăn, chọn theo băm FNV-1a của từ. Mỗi ngăn là JSON → gzip →
/// AES-256-GCM. Tra một từ chỉ giải mã một ngăn nhỏ (vài KB), không quét cả
/// từ điển.
///
/// Mã hóa ngang mức SQLCipher của gói từ điển hiện có (khóa nằm trong ứng
/// dụng: nâng rào cản trích xuất, không phải bảo mật tuyệt đối). Không thêm
/// bản rõ nào của dữ liệu từ điển vào gói ứng dụng.
///
/// Không dùng Flutter: công cụ dựng (`tool/build_senses.dart`) dùng chung.
class SenseCodec {
  const SenseCodec._();

  static const List<int> magic = [0x47, 0x53, 0x4E, 0x31]; // "GSN1"
  static const int bucketCount = 4096;
  static const int _headerSize = 8;
  static const int _nonceSize = 12;

  static final Uint8List _key = _deriveKey();

  static Uint8List _deriveKey() {
    final digest = SHA256Digest();

    return digest.process(Uint8List.fromList(
      utf8.encode('gaplai-senses-v1:4English_vocab_2024_secret_key'),
    ));
  }

  /// Ngăn của [word] (đã viết thường).
  static int bucketOf(String word) {
    var hash = 0x811c9dc5;
    for (final unit in utf8.encode(word)) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }

    return hash % bucketCount;
  }

  /// Dựng tệp từ `{từ: dữ liệu}` — dùng ở công cụ dựng.
  static Uint8List encode(
    Map<String, Object?> entries, {
    Random? random,
  }) {
    final rng = random ?? Random.secure();
    final buckets = List.generate(bucketCount, (_) => <String, Object?>{});
    entries.forEach((word, value) => buckets[bucketOf(word)][word] = value);

    final blobs = <Uint8List>[];
    for (final bucket in buckets) {
      if (bucket.isEmpty) {
        blobs.add(Uint8List(0));
        continue;
      }
      final plain = gzip.encode(utf8.encode(jsonEncode(bucket)));
      final nonce = Uint8List.fromList(
        List.generate(_nonceSize, (_) => rng.nextInt(256)),
      );
      final cipher = _cipher(forEncryption: true, nonce: nonce);
      blobs.add(Uint8List.fromList([
        ...nonce,
        ...cipher.process(Uint8List.fromList(plain)),
      ]));
    }

    final index = ByteData(bucketCount * 8);
    var offset = 0;
    for (var i = 0; i < bucketCount; i++) {
      index
        ..setUint32(i * 8, offset)
        ..setUint32(i * 8 + 4, blobs[i].length);
      offset += blobs[i].length;
    }
    final header = ByteData(_headerSize)..setUint32(4, bucketCount);
    final out = BytesBuilder(copy: false)
      ..add(header.buffer.asUint8List()..setRange(0, 4, magic))
      ..add(index.buffer.asUint8List());
    for (final blob in blobs) {
      out.add(blob);
    }

    return out.takeBytes();
  }

  /// Giải mã ngăn [bucket] của tệp [file]. Ném [FormatException] khi tệp hỏng
  /// hoặc sai khóa (GCM kiểm tra toàn vẹn).
  static Map<String, Object?> decodeBucket(Uint8List file, int bucket) {
    if (file.length < _headerSize ||
        file[0] != magic[0] ||
        file[1] != magic[1] ||
        file[2] != magic[2] ||
        file[3] != magic[3]) {
      throw const FormatException('Không phải tệp nghĩa Gaplai');
    }
    final view = ByteData.sublistView(file);
    final count = view.getUint32(4);
    if (count != bucketCount || bucket < 0 || bucket >= count) {
      throw const FormatException('Sai số ngăn');
    }
    final dataStart = _headerSize + count * 8;
    final offset = view.getUint32(_headerSize + bucket * 8);
    final length = view.getUint32(_headerSize + bucket * 8 + 4);
    if (length == 0) {
      return const {};
    }
    final start = dataStart + offset;
    if (start + length > file.length || length <= _nonceSize) {
      throw const FormatException('Tệp nghĩa bị cắt');
    }
    final blob = Uint8List.sublistView(file, start, start + length);
    final nonce = Uint8List.sublistView(blob, 0, _nonceSize);
    final Uint8List plain;
    try {
      plain = _cipher(forEncryption: false, nonce: nonce)
          .process(Uint8List.sublistView(blob, _nonceSize));
    } on InvalidCipherTextException {
      throw const FormatException('Tệp nghĩa hỏng hoặc sai khóa');
    }
    final json = jsonDecode(utf8.decode(gzip.decode(plain)));

    return json is Map ? json.cast<String, Object?>() : const {};
  }

  static GCMBlockCipher _cipher({
    required bool forEncryption,
    required Uint8List nonce,
  }) =>
      GCMBlockCipher(AESEngine())
        ..init(
          forEncryption,
          AEADParameters(KeyParameter(_key), 128, nonce, Uint8List(0)),
        );
}
