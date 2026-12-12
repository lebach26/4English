// Đo hiệu năng tra từ (SQLCipher + nghĩa có cấu trúc) và dịch câu (ML Kit)
// TRÊN THIẾT BỊ THẬT. Không chạy được trên máy bàn hay trong `flutter test`
// thường (cần plugin native).
//
// Chạy (thiết bị đã nối, xem `flutter devices`):
//
//   cd app
//   flutter test integration_test/lookup_translation_benchmark_test.dart \
//     -d <device-id> --flavor develop
//
// Tùy chọn (--dart-define):
//   BENCH_DOWNLOAD=true   cho phép tải mô hình ML Kit nếu chưa có (đo riêng
//                         thời gian tải); mặc định KHÔNG tải.
//   BENCH_EXPECT_OFFLINE=true  chạy khi máy đang ở chế độ máy bay để kiểm tra
//                         dịch ngoại tuyến (mô hình phải tải trước).
//
// Kết quả in ra dòng `BENCH {json}` (số đo) và `TRANSLATION {json}` (bản dịch
// để chấm chất lượng). Dán các dòng này vào báo cáo; không chép số từ máy bàn.
import 'dart:convert';
import 'dart:io';

import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const bool _allowDownload = bool.fromEnvironment('BENCH_DOWNLOAD');
const bool _expectOffline = bool.fromEnvironment('BENCH_EXPECT_OFFLINE');

/// Từ đại diện: phổ biến, có dạng chia, cụm từ, không có trong từ điển.
const List<String> _words = [
  'run',
  'ran',
  'running',
  'bank',
  'banks',
  'light',
  'negotiate',
  'negotiated',
  'schedule',
  'prefer',
  'book',
  'booked',
  'fine',
  'set',
  'take',
  'took',
  'government',
  'economy',
  'happily',
  'children',
  'roll out',
  'put off',
  'break down',
  'flexible',
  'reluctant',
  'qwertyuiop',
  'Hanoi',
];

/// Bộ câu chấm chất lượng (documents/translation-eval-set.md) + câu hỏi, phủ
/// định, ngày tháng.
const List<(String, String)> _sentences = [
  ('simple', 'The council approved the new budget on Tuesday.'),
  ('simple', 'Most employees prefer a flexible schedule.'),
  ('number', 'Prices rose by 3.5 percent last month.'),
  ('question', 'Why did the minister resign so suddenly?'),
  ('question', 'Have you ever been to Hanoi?'),
  ('negation', "The company didn't confirm the report."),
  ('negation', 'Nobody has ever seen anything like it.'),
  (
    'long',
    'Although the government had promised to cut taxes before the '
        'election, it raised several levies within months, arguing that the '
        'deficit left by its predecessor gave it no choice.'
  ),
  (
    'long',
    'The report, which was published after a two-year investigation '
        'involving more than 300 witnesses, found no evidence that the company '
        'had deliberately misled regulators.'
  ),
  (
    'long',
    'What matters now is not whether people can work from home, but '
        'how teams decide when it is worth meeting in person.'
  ),
  ('idiom', 'After months of talks, both sides are finally on the same page.'),
  ('idiom', 'The minister said the plan was a drop in the ocean.'),
  ('phrasal', 'The company rolled out the policy last spring.'),
  ('phrasal', 'Talks broke down after the union walked out.'),
  ('phrasal', 'The scheme was put off until next year.'),
  ('context', 'It said the problem had been fixed within hours.'),
  ('context', 'She said she had never doubted her.'),
  ('polysemy', 'The bank held rates at 5%.'),
  ('polysemy', 'The river bank collapsed overnight.'),
  ('quote', '"We will not back down," he said.'),
  ('names', 'Mr. Smith, the U.S. envoy, arrived in Hanoi on Monday.'),
  ('date', 'The talks will resume on March 3, 2027, in Geneva.'),
  ('tech', 'The app uses on-device machine learning to translate text.'),
  (
    'style',
    'Remote work, five years on, is less a revolution than a quiet '
        'renegotiation.'
  ),
];

class _Stats {
  final List<int> micros = [];
  int errors = 0;

  void add(Stopwatch sw) => micros.add(sw.elapsedMicroseconds);

  Map<String, Object?> json(String name,
      {Map<String, Object?> extra = const {}}) {
    final sorted = [...micros]..sort();
    double ms(int i) => sorted[i] / 1000;

    return {
      'metric': name,
      'n': sorted.length,
      'errors': errors,
      if (sorted.isNotEmpty) ...{
        'median_ms': ms(sorted.length ~/ 2),
        'min_ms': ms(0),
        'max_ms': ms(sorted.length - 1),
        // p95 chỉ khi đủ mẫu.
        if (sorted.length >= 20)
          'p95_ms': ms(((sorted.length - 1) * 0.95).round()),
      },
      ...extra,
    };
  }
}

void _report(Map<String, Object?> json) {
  // ignore: avoid_print
  print('BENCH ${jsonEncode({
        ...json,
        'os': Platform.operatingSystem,
        'os_version': Platform.operatingSystemVersion,
        'cpus': Platform.numberOfProcessors,
      })}');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('tra từ: SQLCipher + nghĩa có cấu trúc', (tester) async {
    final source = VocabularyAssetDataSource();
    final rows = AssetDictionaryRowSource(source);
    final senses = AssetSenseSource();

    // 1. Mở DB (chép asset nếu cần + mở SQLCipher) — đo riêng.
    final open = Stopwatch()..start();
    await source.warmUp();
    open.stop();
    _report({
      'metric': 'db_open',
      'value_ms': open.elapsedMicroseconds / 1000,
    });

    final senseOpen = Stopwatch()..start();
    await senses.warmUp();
    senseOpen.stop();
    _report({
      'metric': 'senses_file_load',
      'value_ms': senseOpen.elapsedMicroseconds / 1000,
    });

    // 2. Kế hoạch truy vấn: phải dùng chỉ mục idx_vocab_word.
    final plan = await source.explainLookupPlan(3);
    _report({
      'metric': 'query_plan',
      'plan': plan.map((r) => r['detail']).toList()
    });

    // 3. Truy vấn thô (bỏ cache của repository): mỗi từ một lượt, lặp 5 vòng.
    final rawCold = _Stats();
    final rawWarm = _Stats();
    for (var round = 0; round < 5; round++) {
      for (final w in _words) {
        final sw = Stopwatch()..start();
        try {
          await rows.findRows([w.toLowerCase()]);
        } catch (_) {
          (round == 0 ? rawCold : rawWarm).errors++;
        }
        sw.stop();
        (round == 0 ? rawCold : rawWarm).add(sw);
      }
    }
    _report(rawCold.json('sqlcipher_query_first_round'));
    _report(rawWarm.json('sqlcipher_query_repeat_rounds'));

    // 4. Đường tra đầy đủ của ứng dụng (dạng gốc + nghĩa có cấu trúc + cache).
    final repo = DictionaryRepositoryImpl(rows, senses);
    final miss = _Stats();
    final hit = _Stats();
    var found = 0;
    for (final w in _words) {
      final sw = Stopwatch()..start();
      final r = await repo.lookup(w);
      sw.stop();
      miss.add(sw);
      if (r.found) {
        found++;
      }
    }
    for (var i = 0; i < 3; i++) {
      for (final w in _words) {
        final sw = Stopwatch()..start();
        await repo.lookup(w);
        sw.stop();
        hit.add(sw);
      }
    }
    _report(miss.json('lookup_cache_miss', extra: {
      'dataset_words': _words.length,
      'found': found,
    }));
    _report(hit.json('lookup_cache_hit', extra: {
      'hit_rate': 1.0,
    }));

    // 5. Xếp nghĩa theo câu (thuần Dart).
    final entry = (await repo.lookup('light')).entry!;
    final rank = _Stats();
    for (var i = 0; i < 50; i++) {
      final sw = Stopwatch()..start();
      const SenseRanker().rank(
        senses: entry.senseDetails,
        sentence: 'Turn left at the traffic light near the school.',
        surface: 'light',
        preferred: entry.senses.join('; '),
      );
      sw.stop();
      rank.add(sw);
    }
    _report(rank.json('sense_ranking', extra: {
      'senses': entry.senseDetails.length,
    }));
  });

  testWidgets('dịch câu: ML Kit trên máy', (tester) async {
    final connectivity = ConnectivityRepositoryImpl();
    final service = MlKitTranslationService(PluginMlKitBridge(), connectivity);
    final repo = TranslationRepositoryImpl(service);

    final check = Stopwatch()..start();
    var state = await service.refresh();
    check.stop();
    _report({
      'metric': 'model_check',
      'value_ms': check.elapsedMicroseconds / 1000,
      'state': state.name,
      'online': await connectivity.isOnline(),
      'unmetered': await connectivity.isOnUnmeteredNetwork(),
    });

    if (state != TranslationModelState.ready) {
      // Khi chưa có mô hình: phải báo đúng lỗi, KHÔNG tự tải.
      final r = await repo.translate('Hello.');
      _report(
          {'metric': 'translate_without_model', 'failure': r.failure?.name});
      if (!_allowDownload) {
        _report({
          'metric': 'skipped',
          'reason':
              'Chưa có mô hình; chạy lại với --dart-define=BENCH_DOWNLOAD=true',
        });

        return;
      }
      // Tải mô hình — đo riêng, không lẫn vào độ trễ dịch.
      final download = Stopwatch()..start();
      state = await service.download(unmeteredOnly: false);
      download.stop();
      _report({
        'metric': 'model_download',
        'value_ms': download.elapsedMicroseconds / 1000,
        'state': state.name,
      });
      if (state != TranslationModelState.ready) {
        return;
      }
    }

    if (_expectOffline) {
      _report({
        'metric': 'offline_mode',
        'online': await connectivity.isOnline(),
      });
    }

    // Câu đầu sau khi khởi tạo bộ dịch (gồm nạp mô hình vào bộ nhớ).
    final first = Stopwatch()..start();
    final firstResult = await service.translate(_sentences.first.$2);
    first.stop();
    _report({
      'metric': 'translate_first_after_init',
      'value_ms': first.elapsedMicroseconds / 1000,
      'ok': firstResult.isSuccess,
    });

    // Câu nóng: ngắn và dài, gọi thẳng động cơ (không cache).
    final short = _Stats();
    final long = _Stats();
    for (final (kind, sentence) in _sentences) {
      final sw = Stopwatch()..start();
      final r = await service.translate(sentence);
      sw.stop();
      final stats = sentence.length > 100 ? long : short;
      if (r.isSuccess) {
        stats.add(sw);
      } else {
        stats.errors++;
      }
      // ignore: avoid_print
      print('TRANSLATION ${jsonEncode({
            'kind': kind,
            'en': sentence,
            'vi': r.text,
            'failure': r.failure?.name,
            'ms': sw.elapsedMicroseconds / 1000,
          })}');
    }
    _report(short.json('translate_warm_short'));
    _report(long.json('translate_warm_long'));

    // Dịch lại cùng câu qua tầng ứng dụng (cache).
    await repo.translate(_sentences[1].$2);
    final cached = _Stats();
    for (var i = 0; i < 20; i++) {
      final sw = Stopwatch()..start();
      await repo.translate(_sentences[1].$2);
      sw.stop();
      cached.add(sw);
    }
    _report(cached.json('translate_repeat_cached'));

    await service.release();
  });
}
