import 'dart:async';

import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

/// Động cơ giả: dịch bằng cách thêm tiền tố, đếm số lần gọi.
class _Engine implements SentenceTranslationEngine {
  int calls = 0;
  final List<String> inputs = [];
  Duration delay = Duration.zero;
  TranslationResult Function(String text)? answer;
  Completer<void>? gate;

  @override
  Future<TranslationResult> translate(String text) async {
    calls++;
    inputs.add(text);
    if (gate != null) {
      await gate!.future;
    }
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }

    return answer?.call(text) ?? TranslationResult.success('VI($text)');
  }
}

void main() {
  late _Engine engine;
  late TranslationRepositoryImpl repo;

  setUp(() {
    engine = _Engine();
    repo = TranslationRepositoryImpl(engine);
  });

  test('dịch lại cùng câu (khác khoảng trắng): có ngay, không gọi động cơ',
      () async {
    final first = await repo.translate('Banks  agreed.\n');
    expect(repo.peek('Banks agreed.'), 'VI(Banks agreed.)');

    final again = await repo.translate(' Banks agreed. ');

    expect(first.text, again.text);
    expect(engine.calls, 1);
  });

  test('bấm Dịch câu nhiều lần khi lần đầu chưa xong: dịch một lần', () async {
    engine.gate = Completer();
    final a = repo.translate('One.');
    final b = repo.translate('One.');
    engine.gate!.complete();

    expect((await a).text, (await b).text);
    expect(engine.calls, 1);
  });

  test('lỗi không bị cache: bấm lại thì dịch lại', () async {
    engine.answer = (_) =>
        const TranslationResult.failure(TranslationFailure.offlineNoModel);
    final failed = await repo.translate('One.');
    engine.answer = null;
    final ok = await repo.translate('One.');

    expect(failed.failure, TranslationFailure.offlineNoModel);
    expect(ok.isSuccess, isTrue);
    expect(engine.calls, 2);
  });

  test('bản dịch rỗng là lỗi, không hiện khung trống', () async {
    engine.answer = (_) => const TranslationResult.success('   ');

    final r = await repo.translate('One.');

    expect(r.isSuccess, isFalse);
    expect(repo.peek('One.'), isNull);
  });

  test('động cơ ném lỗi hoặc treo: trả lỗi, không treo bảng tra', () async {
    final throwing = TranslationRepositoryImpl(_Throwing());
    expect(
        (await throwing.translate('One.')).failure, TranslationFailure.failed);

    // Hết giờ.
    final slow = _Engine()..gate = Completer();
    final slowRepo = TranslationRepositoryImpl.withTimeout(
      slow,
      const Duration(milliseconds: 50),
    );
    expect((await slowRepo.translate('Stuck.')).failure,
        TranslationFailure.failed);
  });

  test('đầu vào rỗng hoặc quá dài: từ chối, không gọi động cơ', () async {
    expect((await repo.translate('   ')).isSuccess, isFalse);
    expect(
      (await repo.translate('word ' * 1000)).isSuccess,
      isFalse,
    );
    expect(engine.calls, 0);
  });

  test('câu dài: chia theo ranh giới câu/mệnh đề, dịch hết rồi ghép', () async {
    final sentence = '${'This is a fairly long clause about the economy, ' * 8}'
        'and it ends here. ${'Another long sentence follows the first one. ' * 10}';

    final r = await repo.translate(sentence);

    expect(engine.calls, greaterThan(1));
    expect(
      engine.inputs
          .every((p) => p.length <= TranslationRepositoryImpl.maxChunk),
      isTrue,
    );
    // Không mất chữ nào khi chia.
    expect(
      engine.inputs.join(' '),
      TranslationRepositoryImpl.normalize(sentence),
    );
    expect(r.isSuccess, isTrue);
  });

  test('một phần của câu dài lỗi: cả câu báo lỗi (không ghép nửa vời)',
      () async {
    var n = 0;
    engine.answer = (t) => ++n == 2
        ? const TranslationResult.failure(TranslationFailure.failed)
        : TranslationResult.success('VI($t)');

    final r = await repo.translate('Short sentence here. ' * 60);

    expect(r.isSuccess, isFalse);
    expect(repo.peek('Short sentence here. ' * 60), isNull);
  });
}

class _Throwing implements SentenceTranslationEngine {
  @override
  Future<TranslationResult> translate(String text) =>
      Future.error(StateError('model crashed'));
}
