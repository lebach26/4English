import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:data/data.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/build_senses.dart';

// Đoạn FVDP thật (anhviet109K.txt), rút gọn.
const _fvdp = '''
@bank /bæɳk/
*  danh từ
- đê, gờ, ụ (đất, đá)
- bờ (sông, hồ, kênh, lạch, ruộng...)
=big banks of snow+ những đống tuyết lớn
*  động từ
- đắp bờ (để ngăn)
=to bank up a river+ đắp bờ ngăn sông
!to bank on
- tin cậy vào
@negotiate /ni'gouʃieit/
*  động từ
- (thương nghiệp),  (chính trị) điều đình, đàm phán, thương lượng, dàn xếp
=to negotiate a treaty+ đàm phán để ký một hiệp ước
@bank
*  danh từ
- nhà ngân hàng
''';

final File _assetFile = File('../app/assets/data/vocab_senses.bin');

void main() {
  group('FvdpParser (công cụ dựng)', () {
    final parsed = FvdpParser().parse(_fvdp.split('\n'));

    test('gộp các khối cùng từ, giữ từ loại và ví dụ, bỏ thành ngữ', () {
      final bank = parsed['bank']!;
      expect(bank.map((g) => g.pos), ['noun', 'verb', 'noun']);
      expect(bank[0].senses[1].text, 'bờ (sông, hồ, kênh, lạch, ruộng...)');
      expect(bank[0].senses[1].examples.single,
          ['big banks of snow', 'những đống tuyết lớn']);
      expect(bank[2].senses.single.text, 'nhà ngân hàng');
      // "tin cậy vào" thuộc thành ngữ "to bank on", không phải nghĩa của bank.
      expect(
        bank.expand((g) => g.senses).map((s) => s.text),
        isNot(contains('tin cậy vào')),
      );
    });

    test('nhãn đứng đầu nghĩa tách khỏi chữ nghĩa', () {
      final s = parsed['negotiate']!.single.senses.single;
      expect(s.tags, ['thương nghiệp', 'chính trị']);
      expect(s.text, 'điều đình, đàm phán, thương lượng, dàn xếp');
    });
  });

  group('SenseCodec', () {
    test('mã hóa rồi giải mã đúng; tệp bị sửa thì báo hỏng (GCM)', () {
      final bytes = SenseCodec.encode(
        {
          'bank': encodeGroups(FvdpParser().parse(_fvdp.split('\n'))['bank']!),
        },
        random: Random(1),
      );
      final senses = AssetSenseSource.parse(
        SenseCodec.decodeBucket(bytes, SenseCodec.bucketOf('bank'))['bank'],
      );
      expect(senses.map((s) => s.text), contains('nhà ngân hàng'));

      final tampered = Uint8List.fromList(bytes)..[bytes.length - 3] ^= 0xFF;
      expect(
        () => SenseCodec.decodeBucket(
          tampered,
          SenseCodec.bucketOf('bank'),
        ),
        throwsFormatException,
      );
      // Không chứa chữ rõ của nghĩa.
      expect(String.fromCharCodes(bytes).contains('ngân'), isFalse);
    });
  });

  group('Tệp nghĩa thật (app/assets/data/vocab_senses.bin)', () {
    test('bank có cả nghĩa "bờ" và "ngân hàng", theo từ loại, kèm ví dụ',
        () async {
      final source = AssetSenseSource.fromBytes(_assetFile.readAsBytesSync());

      final bank = await source.sensesOf('bank');
      final light = await source.sensesOf('light');

      expect(
          bank.map((s) => s.text),
          containsAll(
              ['bờ (sông, hồ, kênh, lạch, ruộng...)', 'nhà ngân hàng']));
      expect(light.map((s) => s.pos).toSet(),
          containsAll({'noun', 'adjective', 'verb'}));
      expect(light.any((s) => s.examples.isNotEmpty), isTrue);
      expect(await source.sensesOf('zzzz-not-a-word'), isEmpty);
    });

    test('đo: giải mã một ngăn (cache lạnh) và tra lại (cache nóng) — MÁY BÀN',
        () async {
      final bytes = _assetFile.readAsBytesSync();
      final words = [
        'bank',
        'light',
        'run',
        'book',
        'fine',
        'set',
        'take',
        'negotiate',
        'schedule',
        'prefer'
      ];

      final cold = <int>[];
      final warm = <int>[];
      final source = AssetSenseSource.fromBytes(bytes);
      for (final w in words) {
        final sw = Stopwatch()..start();
        await source.sensesOf(w);
        cold.add(sw.elapsedMicroseconds);
      }
      for (final w in words) {
        final sw = Stopwatch()..start();
        await source.sensesOf(w);
        warm.add(sw.elapsedMicroseconds);
      }
      cold.sort();
      warm.sort();
      // ignore: avoid_print
      print('ĐO nghĩa (máy bàn, ${bytes.length ~/ 1024} KB, ${words.length} '
          'từ): lạnh trung vị ${cold[cold.length ~/ 2]} µs, lớn nhất '
          '${cold.last} µs; nóng trung vị ${warm[warm.length ~/ 2]} µs');
      expect(warm[warm.length ~/ 2], lessThan(cold[cold.length ~/ 2] + 1));
    });
  });

  group('DictionaryRepository + nghĩa có cấu trúc', () {
    test('mục từ có senseDetails; tệp nghĩa lỗi thì vẫn tra được nghĩa phẳng',
        () async {
      final rows = _Rows();
      final ok = DictionaryRepositoryImpl(
        rows,
        AssetSenseSource.fromBytes(_assetFile.readAsBytesSync()),
      );
      final broken = DictionaryRepositoryImpl(
        rows,
        AssetSenseSource.fromBytes(Uint8List.fromList([1, 2, 3])),
      );

      final a = await ok.lookup('banks');
      final b = await broken.lookup('banks');

      expect(a.entry!.senseDetails, isNotEmpty);
      expect(b.entry!.senses, ['Ngân hàng']);
      expect(b.entry!.senseDetails, isEmpty);
    });
  });
}

class _Rows implements DictionaryRowSource {
  @override
  Future<Map<String, Map<String, Object?>>> findRows(
          List<String> words) async =>
      {
        if (words.contains('bank'))
          'bank': {
            'word': 'bank',
            'part_of_speech': 'noun',
            'meaning_vi': 'Ngân hàng',
          },
      };

  @override
  Future<void> warmUp() async {}
}
