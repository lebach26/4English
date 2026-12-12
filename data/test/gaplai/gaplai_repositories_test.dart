import 'dart:io';

import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRows implements DictionaryRowSource {
  _FakeRows(this.rows, {this.delay = Duration.zero});

  final Map<String, Map<String, Object?>> rows;

  /// Giả lập độ trễ một lượt đi về qua kênh plugin SQLCipher.
  final Duration delay;

  /// Số lượt truy vấn — mỗi lượt là một lần đi về qua kênh plugin.
  int queries = 0;
  int warmUps = 0;

  @override
  Future<Map<String, Map<String, Object?>>> findRows(List<String> words) async {
    queries++;
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }

    return {
      for (final w in words)
        if (rows[w] case final row?) w: row,
    };
  }

  @override
  Future<void> warmUp() async => warmUps++;
}

const _negotiate = DictionaryEntry(
  lemma: 'negotiate',
  senses: ['thương lượng', 'dàn xếp'],
  partOfSpeech: 'verb',
);

void main() {
  late Directory dir;
  final now = DateTime(2026, 10, 15, 9);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('gaplai_test');
  });

  tearDown(() async {
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  });

  Future<GaplaiLocalStore> openStore() =>
      GaplaiLocalStore.openAt(File('${dir.path}/store.json'), now: now);

  group('GaplaiLocalStore', () {
    test('lần đầu có sẵn bài mẫu và ghi được xuống tệp', () async {
      final store = await openStore();

      expect(store.articles.single.id, SampleArticle.id);
      expect(store.articles.single.isSample, isTrue);
      expect(File('${dir.path}/store.json').existsSync(), isTrue);
    });

    test('dữ liệu còn nguyên sau khi mở lại', () async {
      final store = await openStore();
      final repo = LearningRepositoryImpl.withClock(store, () => now);
      await repo.save(
        entry: _negotiate,
        surface: 'negotiated',
        sentence: 'They negotiated the hours.',
        sense: 'thương lượng',
        articleId: 'a1',
        articleTitle: 'Remote work',
        articleUrl: 'https://a.example',
      );

      final reopened = await openStore();
      final item = reopened.items.single;
      expect(item.lemma, 'negotiate');
      expect(item.sentences.single.surface, 'negotiated');
      expect(item.review.dueAt, DateTime(2026, 10, 16));
    });

    test('tệp hỏng không làm sập ứng dụng', () async {
      await File('${dir.path}/store.json').writeAsString('{not json');

      final store = await openStore();

      expect(store.articles.single.id, SampleArticle.id);
      expect(File('${dir.path}/store.json.corrupt').existsSync(), isTrue);
    });
  });

  group('LearningRepository — YC-4', () {
    test('lưu mới, thêm câu cho dạng khác, không tạo bản trùng', () async {
      final repo = LearningRepositoryImpl.withClock(await openStore(), () => now);

      expect(
        await repo.save(
          entry: _negotiate,
          surface: 'negotiate',
          sentence: 'Employees negotiate their hours.',
          sense: 'thương lượng',
        ),
        SaveOutcome.newItem,
      );
      expect(
        await repo.save(
          entry: _negotiate,
          surface: 'negotiated',
          sentence: 'We negotiated a deal.',
          sense: 'dàn xếp',
        ),
        SaveOutcome.addedSentence,
      );
      expect(
        await repo.save(
          entry: _negotiate,
          surface: 'negotiate',
          sentence: 'Employees negotiate their hours.',
          sense: 'thương lượng',
        ),
        SaveOutcome.alreadySaved,
      );

      final item = repo.items.single;
      expect(item.sentences, hasLength(2));
      // Mỗi câu gốc giữ nghĩa đã chọn của riêng nó (YC-4.10).
      expect(item.sentences.map((s) => s.sense), ['thương lượng', 'dàn xếp']);
    });

    test('bỏ lưu câu cuối cùng thì xóa cả mục (YC-4.6)', () async {
      final repo = LearningRepositoryImpl.withClock(await openStore(), () => now);
      await repo.save(
        entry: _negotiate,
        surface: 'negotiate',
        sentence: 'A.',
        sense: 'thương lượng',
      );

      await repo.unsave(lemma: 'negotiate', sentence: 'A.');

      expect(repo.items, isEmpty);
    });

    test('xóa mục rồi hoàn tác thì mục quay lại nguyên vẹn (YC-8.5)', () async {
      final repo = LearningRepositoryImpl.withClock(await openStore(), () => now);
      await repo.save(
        entry: _negotiate,
        surface: 'negotiate',
        sentence: 'A.',
        sense: 'thương lượng',
      );
      final item = repo.items.single;

      await repo.deleteItem(item.id);
      expect(repo.items, isEmpty);
      await repo.restoreItem(item);

      expect(repo.items.single.id, item.id);
    });

    test('chấm rồi hoàn tác: lịch về như cũ, bản ghi đánh dấu đã hủy', () async {
      final repo = LearningRepositoryImpl.withClock(await openStore(), () => now);
      await repo.save(
        entry: _negotiate,
        surface: 'negotiate',
        sentence: 'A.',
        sense: 'thương lượng',
      );
      final item = repo.items.single;
      const scheduler = ReviewScheduler();
      final next = scheduler.remembered(item.review, now);

      await repo.recordGrade(
        itemId: item.id,
        next: next,
        remembered: true,
        cardType: CardType.bySentence,
        at: now,
      );
      expect(repo.items.single.review.step, 1);

      await repo.undoGrade(itemId: item.id, previous: item.review);

      expect(repo.items.single.review.step, 0);
      expect(repo.reviewLog.single.undone, isTrue);
    });
  });

  group('ArticleRepository — YC-10', () {
    Article article(String id, {DateTime? at}) => Article(
          id: id,
          url: 'https://$id',
          title: id,
          domain: id,
          firstOpenedAt: at ?? now,
          lastReadAt: at ?? now,
        );

    test('mở lại cùng link không tạo bản ghi mới (YC-10.4)', () async {
      final repo = ArticleRepositoryImpl(await openStore());
      await repo.open(article('a.example/x'));
      await repo.updateProgress('a.example/x', position: 0.4, farthest: 0.5);
      await repo.open(article('a.example/x', at: now.add(const Duration(hours: 1))));

      final saved = repo.byId('a.example/x')!;
      expect(repo.articles.where((a) => a.id == 'a.example/x'), hasLength(1));
      expect(saved.position, 0.4);
      expect(saved.progress, 0.5);
    });

    test('tiến độ là vị trí xa nhất; tới 90% thì Đã đọc xong (YC-10.2, 10.3)',
        () async {
      final repo = ArticleRepositoryImpl(await openStore());
      await repo.open(article('b'));

      await repo.updateProgress('b', position: 0.6, farthest: 0.6);
      await repo.updateProgress('b', position: 0.2, farthest: 0.2);
      expect(repo.byId('b')!.progress, 0.6);
      expect(repo.byId('b')!.position, 0.2);

      await repo.updateProgress('b', position: 0.95, farthest: 0.95);
      expect(repo.byId('b')!.status, ArticleStatus.done);

      await repo.setStatus('b', ArticleStatus.reading);
      expect(repo.byId('b')!.status, ArticleStatus.reading);
      expect(repo.byId('b')!.progress, lessThan(0.9));
    });

    test('thẻ Đọc tiếp: bài đang đọc gần nhất trong 7 ngày (YC-8.9)', () async {
      final repo = ArticleRepositoryImpl(await openStore());
      await repo.open(article('old', at: now.subtract(const Duration(days: 8))));
      final later = now.add(const Duration(hours: 1));
      await repo.open(article('new', at: later));

      expect(repo.continueCandidate(later)!.id, 'new');

      await repo.setHiddenFromContinue('new', hidden: true);
      // Bài mẫu (mở lúc `now`) là bài kế tiếp thỏa điều kiện; bài 8 ngày
      // trước đã tự rời thẻ.
      expect(repo.continueCandidate(later)!.id, SampleArticle.id);
      await repo.setHiddenFromContinue(SampleArticle.id, hidden: true);
      expect(repo.continueCandidate(later), isNull);
    });

    test('xóa toàn bộ lịch sử rồi hoàn tác (YC-10.8)', () async {
      final repo = ArticleRepositoryImpl(await openStore());
      await repo.open(article('c'));
      final before = repo.articles;

      await repo.deleteAll();
      expect(repo.articles, isEmpty);
      await repo.restore(before);

      expect(repo.articles.map((a) => a.id), containsAll(['c', SampleArticle.id]));
    });
  });

  group('Settings và xóa toàn bộ — YC-6.3, 6.5', () {
    test('lưu đồng ý; xóa toàn bộ giữ đồng ý, đổi mã cài đặt', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final settings = SettingsRepositoryImpl(prefs);
      final store = await openStore();
      final learning = LearningRepositoryImpl.withClock(store, () => now);
      await learning.save(
        entry: _negotiate,
        surface: 'negotiate',
        sentence: 'A.',
        sense: 'thương lượng',
      );
      await settings.update((s) => s.copyWith(
            consent: ConsentRecord(granted: true, at: now, policyVersion: '1.1'),
            onboardingDone: true,
            coachMarkSeen: true,
          ));
      final oldInstallId = settings.current.installId;

      await DataResetRepositoryImpl(store, settings).wipeAll();

      expect(learning.items, isEmpty);
      expect(store.articles.single.id, SampleArticle.id);
      expect(settings.current.hasConsent, isTrue);
      expect(settings.current.onboardingDone, isTrue);
      expect(settings.current.coachMarkSeen, isFalse);
      expect(settings.current.installId, isNot(oldInstallId));

      // Đọc lại từ SharedPreferences.
      final reloaded = SettingsRepositoryImpl(prefs);
      expect(reloaded.current.consent!.policyVersion, '1.1');
    });

    test('vắng từ 3 ngày thì là người quay lại (YC-8.10)', () async {
      SharedPreferences.setMockInitialValues({});
      final settings = SettingsRepositoryImpl(await SharedPreferences.getInstance());

      await settings.recordAppOpen(now);
      expect(settings.current.isReturningAfterAway, isFalse);
      await settings.recordAppOpen(now.add(const Duration(days: 1)));
      expect(settings.current.isReturningAfterAway, isFalse);
      await settings.recordAppOpen(now.add(const Duration(days: 5)));
      expect(settings.current.isReturningAfterAway, isTrue);
    });
  });

  group('DictionaryRepository — YC-2', () {
    final repo = DictionaryRepositoryImpl(_FakeRows({
      'run': {
        'word': 'run',
        'phonetic': '/rʌn/',
        'part_of_speech': 'verb',
        'meaning_vi': 'chạy; điều hành',
        'example': 'Run!',
      },
      'roll out': {
        'word': 'roll out',
        'phonetic': '',
        'part_of_speech': 'phrasal verb',
        'meaning_vi': 'triển khai',
        'example': '',
      },
    }));

    test('dạng chia tra theo từ gốc và ghi dạng từ (YC-2.2)', () async {
      final result = await repo.lookup('ran,');

      expect(result.found, isTrue);
      expect(result.surface, 'ran');
      expect(result.entry!.lemma, 'run');
      expect(result.entry!.senses, ['chạy', 'điều hành']);
      expect(result.form, WordForm.past);
    });

    test('-s của động từ là ngôi thứ ba', () async {
      final result = await repo.lookup('runs');

      expect(result.form, WordForm.thirdPerson);
    });

    test('cụm có từ đầu ở dạng chia vẫn tra được (YC-2.4)', () async {
      final result = await repo.lookup('rolled out');

      expect(result.entry!.lemma, 'roll out');
      expect(result.entry!.isPhrase, isTrue);
    });

    test('không có trong từ điển; viết hoa thì có thể là tên riêng', () async {
      final result = await repo.lookup('Hanoi');

      expect(result.found, isFalse);
      expect(result.mayBeProperNoun, isTrue);
    });
  });

  group('Tra từ nhanh: gộp truy vấn, cache, khử trùng', () {
    Map<String, Map<String, Object?>> pack() => {
          'run': {
            'word': 'run',
            'part_of_speech': 'verb',
            'meaning_vi': 'chạy; điều hành',
          },
          'negotiate': {
            'word': 'negotiate',
            'part_of_speech': 'verb',
            'meaning_vi': 'thương lượng',
          },
        };

    test('một từ ở dạng chia: MỘT lượt truy vấn cho mọi dạng gốc', () async {
      final rows = _FakeRows(pack());
      final repo = DictionaryRepositoryImpl(rows);

      final ran = await repo.lookup('ran');
      final negotiated = await repo.lookup('negotiated,');

      expect(ran.entry!.lemma, 'run');
      expect(negotiated.entry!.lemma, 'negotiate');
      expect(rows.queries, 2);
    });

    test('tra lại cùng từ: không truy vấn nữa; peek có ngay, đồng bộ',
        () async {
      final rows = _FakeRows(pack());
      final repo = DictionaryRepositoryImpl(rows);

      expect(repo.peek('negotiate'), isNull);
      await repo.lookup('negotiate');
      final again = await repo.lookup('negotiate.');

      expect(rows.queries, 1);
      expect(again.entry!.lemma, 'negotiate');
      // Dấu câu ở hai đầu không đổi khóa cache.
      expect(repo.peek('“negotiate”')!.entry!.lemma, 'negotiate');
    });

    test('chạm cùng từ nhiều lần khi lần đầu chưa xong: chỉ một truy vấn',
        () async {
      final rows = _FakeRows(pack(), delay: const Duration(milliseconds: 20));
      final repo = DictionaryRepositoryImpl(rows);

      final results = await Future.wait([
        repo.lookup('run'),
        repo.lookup('run'),
        repo.lookup('run'),
      ]);

      expect(rows.queries, 1);
      expect(results.map((r) => r.entry!.lemma).toSet(), {'run'});
    });

    test(
        'lỗi đọc gói từ điển → DictionaryUnavailableException; không giữ '
        'trong cache: lần sau tra lại', () async {
      final rows = _FlakyRows(pack());
      final repo = DictionaryRepositoryImpl(rows);

      await expectLater(
        repo.lookup('run'),
        throwsA(isA<DictionaryUnavailableException>()),
      );
      expect(repo.peek('run'), isNull);
      final retry = await repo.lookup('run');

      expect(retry.entry!.lemma, 'run');
      expect(rows.calls, 2);
    });

    test('cache có giới hạn (LRU): từ cũ nhất bị bỏ, từ vừa dùng được giữ',
        () async {
      final rows = _FakeRows(pack());
      final repo = DictionaryRepositoryImpl(rows);

      await repo.lookup('run');
      for (var i = 0; i < DictionaryRepositoryImpl.cacheSize; i++) {
        await repo.lookup('word$i');
        if (i == 10) {
          // Dùng lại "run": đưa lên cuối, không bị bỏ.
          await repo.lookup('run');
        }
      }
      await repo.lookup('one-more');

      expect(repo.peek('run'), isNotNull);
      expect(repo.peek('word0'), isNull);
    });

    test('đo: độ trễ một lần chạm khi mỗi lượt truy vấn mất 15 ms', () async {
      final rows = _FakeRows(pack(), delay: const Duration(milliseconds: 15));
      final repo = DictionaryRepositoryImpl(rows);

      final cold = Stopwatch()..start();
      await repo.lookup('negotiated');
      cold.stop();
      final warm = Stopwatch()..start();
      await repo.lookup('negotiated');
      warm.stop();

      // Cách cũ tra lần lượt từng dạng gốc cho tới khi thấy: "negotiated" cần
      // ${const Lemmatizer().candidates('negotiated').length} dạng → tới bấy
      // nhiêu lượt. Nay: 1 lượt; tra lại: 0 lượt.
      final oldTrips = const Lemmatizer()
              .candidates('negotiated')
              .indexWhere((c) => c.lemma == 'negotiate') +
          1;
      // ignore: avoid_print
      print('ĐO tra "negotiated": lượt truy vấn cũ=$oldTrips, mới=1; '
          'lần đầu=${cold.elapsedMilliseconds} ms, tra lại='
          '${warm.elapsedMicroseconds} µs');
      expect(rows.queries, 1);
      expect(oldTrips, greaterThanOrEqualTo(1));
      expect(warm.elapsedMilliseconds, lessThan(5));
    });

    test('warmUp mở sẵn gói từ điển', () async {
      final rows = _FakeRows(pack());
      await DictionaryRepositoryImpl(rows).warmUp();

      expect(rows.warmUps, 1);
    });
  });
}

class _FlakyRows implements DictionaryRowSource {
  _FlakyRows(this.rows);

  final Map<String, Map<String, Object?>> rows;
  int calls = 0;

  @override
  Future<Map<String, Map<String, Object?>>> findRows(List<String> words) async {
    calls++;
    if (calls == 1) {
      throw StateError('DB chưa mở được');
    }

    return {
      for (final w in words)
        if (rows[w] case final row?) w: row,
    };
  }

  @override
  Future<void> warmUp() async {}
}
