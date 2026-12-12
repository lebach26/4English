import 'dart:async';

import 'package:app/app.dart';
import 'package:app/ui/reader/bloc/reader_bloc.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:resources/resources.dart';

import 'helpers.dart';

// Tra nhiều từ và dịch câu liên tiếp trong lúc đọc (RD-01 + LK-01).

const _sentence2 = 'Employees now negotiate their working hours with managers, '
    'and most prefer a flexible schedule.';

const _prefer = DictionaryEntry(
  lemma: 'prefer',
  partOfSpeech: 'verb',
  senses: ['thích hơn'],
);
const _schedule = DictionaryEntry(
  lemma: 'schedule',
  partOfSpeech: 'noun',
  senses: ['lịch trình'],
);

Future<TestEnv> _openReader(WidgetTester tester) async {
  usePhoneSize(tester);
  final env = await setUpGaplai(
    settings: const AppSettings(
      installId: 't',
      onboardingDone: true,
      coachMarkSeen: true,
    ),
    dictionary: {
      'negotiate': TestData.negotiate,
      'prefer': _prefer,
      'schedule': _schedule,
    },
  );
  GetIt.instance.registerFactory<ReaderBloc>(
    () => ReaderBloc(env.articles, env.learning, env.settings, env.analytics),
  );
  await tester.pumpWidget(
    gaplaiApp(const ReaderPage(articleId: SampleArticle.id)),
  );
  await tester.pumpAndSettle();

  return env;
}

Future<void> _teardown(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  AppFeedback.instance.dismissUndo();
  await tester.pump(const Duration(seconds: 10));
}

Offset _wordCenter(WidgetTester tester, String word) {
  final range = find.textRange.ofSubstring(word).evaluate().first;
  final paragraph = range.renderObject;
  final boxes = paragraph.getBoxesForSelection(
    TextSelection(
      baseOffset: range.textRange.start,
      extentOffset: range.textRange.end,
    ),
  );

  return paragraph.localToGlobal(boxes.first.toRect().center);
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('vào bài: mở sẵn gói từ điển', (tester) async {
    final env = await _openReader(tester);

    expect(env.dictionary.warmUps, 1);
    await _teardown(tester);
  });

  testWidgets(
      'tra sẵn khi ngón tay chạm xuống: nhấc tay là có nghĩa ngay, không '
      'khung xương', (tester) async {
    final env = await _openReader(tester);
    env.dictionary.delay = const Duration(milliseconds: 80);

    final gesture = await tester.startGesture(_wordCenter(tester, 'prefer'));
    // Ngón tay giữ ~100 ms như chạm thật — đủ để tra xong.
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pump();

    expect(find.text('thích hơn'), findsOneWidget);
    expect(find.byType(SkeletonLine), findsNothing);
    // Bảng tra không tra lại: dùng kết quả đã tra sẵn.
    expect(env.dictionary.lookedUp.where((w) => w == 'prefer'), hasLength(1));
    await _teardown(tester);
  });

  testWidgets('chạm lại từ đã tra: hiện nghĩa ở khung đầu tiên', (
    tester,
  ) async {
    final env = await _openReader(tester);
    env.dictionary.delay = const Duration(milliseconds: 200);

    await tester.tapOnText(find.textRange.ofSubstring('schedule').first);
    await tester.pumpAndSettle();
    expect(find.text('lịch trình'), findsOneWidget);

    // Chạm từ khác (khi bảng đang mở — đổi thẳng sang từ đó) rồi quay lại.
    await tester.tapOnText(find.textRange.ofSubstring('prefer').first);
    await tester.pumpAndSettle();
    expect(find.text('thích hơn'), findsOneWidget);
    final lookups = env.dictionary.lookedUp.length;
    await tester.tapOnText(find.textRange.ofSubstring('schedule').first);
    await tester.pump();

    // Khung đầu tiên đã có nghĩa, không khung xương, không tra lại.
    expect(find.text('lịch trình'), findsOneWidget);
    expect(env.dictionary.lookedUp, hasLength(lookups));
    await _teardown(tester);
  });

  testWidgets(
      'chạm liên tiếp hai từ khi từ đầu chưa tra xong: chỉ hiện nghĩa của từ '
      'sau, không lẫn kết quả cũ', (tester) async {
    final env = await _openReader(tester);
    env.dictionary.delay = const Duration(seconds: 1);

    await tester.tapOnText(find.textRange.ofSubstring('prefer').first);
    // Bảng đã trượt lên, "prefer" vẫn đang tra.
    // (Trong lúc bài đang cuộn đưa câu lên, Flutter cố ý không cho chạm vào
    // nội dung — chạm khi đang cuộn là để dừng cuộn.)
    for (var i = 0; i < 7; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tapOnText(find.textRange.ofSubstring('schedule').first);
    // Kết quả của "prefer" về SAU khi đã chuyển sang "schedule".
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('lịch trình'), findsOneWidget);
    expect(find.text('thích hơn'), findsNothing);
    await _teardown(tester);
  });

  testWidgets(
      'dịch câu rồi chạm từ khác CÙNG câu: bản dịch vẫn hiện, không dịch lại; '
      'sang câu khác thì không', (tester) async {
    final env = await _openReader(tester);
    env.translation.answers[_sentence2] =
        'Nhân viên giờ thương lượng giờ làm với quản lý.';

    await tester.tapOnText(find.textRange.ofSubstring('negotiate').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.current.commonTranslate));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nhân viên giờ thương lượng'), findsOneWidget);

    await tester.tapOnText(find.textRange.ofSubstring('schedule').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Nhân viên giờ thương lượng'), findsOneWidget);
    expect(find.text(S.current.lookupHideTranslation), findsOneWidget);
    expect(env.translation.requested, hasLength(1));

    // Câu khác của bài.
    await tester.tapOnText(find.textRange.ofSubstring('argument').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Nhân viên giờ thương lượng'), findsNothing);
    await _teardown(tester);
  });

  testWidgets('ẩn bản dịch: từ sau trong câu không tự hiện lại', (
    tester,
  ) async {
    final env = await _openReader(tester);
    env.translation.answers[_sentence2] = 'Bản dịch câu hai.';

    await tester.tapOnText(find.textRange.ofSubstring('negotiate').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.current.commonTranslate));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.current.lookupHideTranslation));
    await tester.pumpAndSettle();

    await tester.tapOnText(find.textRange.ofSubstring('prefer').first);
    await tester.pumpAndSettle();
    expect(find.text('Bản dịch câu hai.'), findsNothing);
    await _teardown(tester);
  });

  testWidgets('tra từ lỗi (gói từ điển không đọc được): báo và Thử lại', (
    tester,
  ) async {
    final env = await _openReader(tester);
    GetIt.instance.unregister<DictionaryRepository>();
    final flaky = _FlakyDictionary(env.dictionary);
    GetIt.instance.registerSingleton<DictionaryRepository>(flaky);

    await tester.tapOnText(find.textRange.ofSubstring('prefer').first);
    await tester.pumpAndSettle();
    expect(find.text(S.current.lookupError), findsOneWidget);

    await tester.tap(find.text(S.current.commonRetry));
    await tester.pumpAndSettle();
    expect(find.text('thích hơn'), findsOneWidget);
    await _teardown(tester);
  });

  testWidgets(
      'từ điển trên máy không mở được: "Bấm Thử lại"; Thử lại vẫn lỗi thì '
      'khuyên đóng hẳn ứng dụng; mở được thì hiện nghĩa', (tester) async {
    final env = await _openReader(tester);
    final broken = _BrokenDictionary(env.dictionary);
    GetIt.instance
      ..unregister<DictionaryRepository>()
      ..registerSingleton<DictionaryRepository>(broken);

    await tester.tapOnText(find.textRange.ofSubstring('prefer').first);
    await tester.pumpAndSettle();
    expect(find.text(S.current.lookupErrorDictionary), findsOneWidget);
    // Không bảo "mở lại bài".
    expect(find.textContaining('mở lại bài'), findsNothing);

    await tester.tap(find.text(S.current.commonRetry));
    await tester.pumpAndSettle();
    expect(
        find.text(S.current.lookupErrorDictionaryPersistent), findsOneWidget);

    broken.fixed = true;
    await tester.tap(find.text(S.current.commonRetry));
    await tester.pumpAndSettle();
    expect(find.text('thích hơn'), findsOneWidget);
    await _teardown(tester);
  });

  group('Bộ dịch câu chưa có trên máy (YC-3.3)', () {
    Future<TestEnv> openWithoutModel(
      WidgetTester tester, {
      required bool wifi,
    }) async {
      final env = await _openReader(tester);
      env.connectivity.unmetered = wifi;
      env.translation
        ..modelInstalled = false
        ..answers[_sentence2] = 'Bản dịch thật của câu hai.';
      env.models
        ..current = TranslationModelState.notDownloaded
        ..onReady = () => env.translation.modelInstalled = true;
      await tester.tapOnText(find.textRange.ofSubstring('negotiate').first);
      await tester.pumpAndSettle();

      return env;
    }

    testWidgets('Wi-Fi: tự tải, báo đang tải, xong thì dịch luôn', (
      tester,
    ) async {
      final env = await openWithoutModel(tester, wifi: true);
      env.models.gate = Completer();

      await tester.tap(find.text(S.current.commonTranslate));
      await tester.pump();
      await tester.pump();
      expect(find.text(S.current.lookupModelLoading), findsOneWidget);
      expect(find.text(S.current.dlTitle), findsNothing);

      env.models.gate!.complete();
      await tester.pumpAndSettle();

      expect(env.models.downloads, [true]);
      expect(find.text('Bản dịch thật của câu hai.'), findsOneWidget);
      await _teardown(tester);
    });

    testWidgets('dữ liệu di động: hỏi trước; "Để sau" thì không tải', (
      tester,
    ) async {
      final env = await openWithoutModel(tester, wifi: false);

      await tester.tap(find.text(S.current.commonTranslate));
      await tester.pumpAndSettle();
      expect(find.text(S.current.dlTitle), findsOneWidget);

      await tester.tap(find.text(S.current.commonLater));
      await tester.pumpAndSettle();

      expect(env.models.downloads, isEmpty);
      expect(find.text(S.current.lookupTranslateError), findsNothing);
      expect(find.text('Bản dịch thật của câu hai.'), findsNothing);
      await _teardown(tester);
    });

    testWidgets('dữ liệu di động: đồng ý thì tải (không chờ Wi-Fi) rồi dịch', (
      tester,
    ) async {
      final env = await openWithoutModel(tester, wifi: false);

      await tester.tap(find.text(S.current.commonTranslate));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.current.dlNow(S.current.dlNetworkMobile)));
      await tester.pumpAndSettle();

      expect(env.models.downloads, [false]);
      expect(find.text('Bản dịch thật của câu hai.'), findsOneWidget);
      await _teardown(tester);
    });

    testWidgets('tải lỗi: báo lỗi có Thử lại, không hiện bản dịch', (
      tester,
    ) async {
      final env = await openWithoutModel(tester, wifi: true);
      env.models.downloadResult = TranslationModelState.failed;

      await tester.tap(find.text(S.current.commonTranslate));
      await tester.pumpAndSettle();

      expect(find.text(S.current.lookupTranslateError), findsOneWidget);
      expect(find.text('Bản dịch thật của câu hai.'), findsNothing);
      await _teardown(tester);
    });
  });

  group('Nghĩa theo câu đang đọc', () {
    const lightEntry = DictionaryEntry(
      lemma: 'light',
      partOfSpeech: 'verb',
      senses: ['ánh sáng', 'thắp'],
      senseDetails: [
        DictionarySense(pos: 'noun', text: 'ánh sáng, ánh sáng ban ngày'),
        DictionarySense(
          pos: 'noun',
          text: 'nguồn ánh sáng, đèn đuốc',
          examples: [SenseExample('traffic lights', 'đèn giao thông')],
        ),
        DictionarySense(pos: 'adjective', text: 'nhạt (màu sắc)'),
        DictionarySense(
          pos: 'verb',
          text: 'đốt, thắp, châm, nhóm',
          examples: [SenseExample('to light a fire', 'nhóm lửa')],
        ),
      ],
    );

    Future<TestEnv> openArticle(WidgetTester tester) async {
      usePhoneSize(tester);
      final now = DateTime.now();
      final env = await setUpGaplai(
        settings: const AppSettings(
          installId: 't',
          onboardingDone: true,
          coachMarkSeen: true,
        ),
        dictionary: {'light': lightEntry},
        articles: [
          Article(
            id: 'a',
            url: 'https://news.example/a',
            title: 'Camping',
            domain: 'news.example',
            paragraphs: const [
              'We need to light a fire before dark.',
              'Turn left at the traffic light near the school.',
            ],
            firstOpenedAt: now,
            lastReadAt: now,
          ),
        ],
      );
      GetIt.instance.registerFactory<ReaderBloc>(
        () => ReaderBloc(
          env.articles,
          env.learning,
          env.settings,
          env.analytics,
        ),
      );
      await tester.pumpWidget(gaplaiApp(const ReaderPage(articleId: 'a')));
      await tester.pumpAndSettle();

      return env;
    }

    testWidgets(
        'cùng từ "light": câu "to light a fire" → nghĩa động từ đầu, có gợi '
        'ý; Lưu lưu đúng nghĩa đó', (tester) async {
      final env = await openArticle(tester);

      await tester.tapOnText(find.textRange.ofSubstring('light').first);
      await tester.pumpAndSettle();

      final glosses = tester
          .widgetList<SenseRow>(find.byType(SenseRow))
          .map((r) => r.gloss)
          .toList();
      expect(glosses.first, 'đốt, thắp, châm, nhóm');
      expect(find.text(S.current.lookupSenseRanked), findsOneWidget);
      // Nghĩa khác từ loại ghi kèm từ loại.
      expect(glosses, contains(startsWith('(')));

      await tester.tap(find.text(S.current.lookupSave));
      await tester.pumpAndSettle();
      expect(
        env.learning.items.single.sentences.single.sense,
        'đốt, thắp, châm, nhóm',
      );
      await _teardown(tester);
    });

    testWidgets('câu "traffic light" → nghĩa "đèn" xếp đầu', (tester) async {
      await openArticle(tester);

      await tester.tapOnText(find.textRange.ofSubstring('light').last);
      await tester.pumpAndSettle();

      final glosses = tester
          .widgetList<SenseRow>(find.byType(SenseRow))
          .map((r) => r.gloss)
          .toList();
      expect(glosses.first, 'nguồn ánh sáng, đèn đuốc');
      await _teardown(tester);
    });
  });

  testWidgets('vào bài khi có Wi-Fi: tải nền bộ dịch; rời bài: giải phóng', (
    tester,
  ) async {
    usePhoneSize(tester);
    final env = await setUpGaplai(
      settings: const AppSettings(
        installId: 't',
        onboardingDone: true,
        coachMarkSeen: true,
      ),
    );
    env.models.current = TranslationModelState.notDownloaded;
    GetIt.instance.registerFactory<ReaderBloc>(
      () => ReaderBloc(env.articles, env.learning, env.settings, env.analytics),
    );
    await tester.pumpWidget(
      gaplaiApp(const ReaderPage(articleId: SampleArticle.id)),
    );
    await tester.pumpAndSettle();
    expect(env.models.downloads, [true]);

    await _teardown(tester);
    expect(env.models.releases, 1);
  });
}

/// Gói từ điển không mở được cho tới khi [fixed].
class _BrokenDictionary implements DictionaryRepository {
  _BrokenDictionary(this._inner);

  final DictionaryRepository _inner;
  bool fixed = false;

  @override
  Future<LookupResult> lookup(String text) => fixed
      ? _inner.lookup(text)
      : Future.error(const DictionaryUnavailableException('locked'));

  @override
  LookupResult? peek(String text) => fixed ? _inner.peek(text) : null;

  @override
  Future<void> warmUp() async {}
}

/// Lần tra đầu lỗi, các lần sau bình thường.
class _FlakyDictionary implements DictionaryRepository {
  _FlakyDictionary(this._inner);

  final DictionaryRepository _inner;
  int _calls = 0;

  @override
  Future<LookupResult> lookup(String text) {
    _calls++;
    if (_calls == 1) {
      return Future.error(StateError('DB'));
    }

    return _inner.lookup(text);
  }

  @override
  LookupResult? peek(String text) => _calls <= 1 ? null : _inner.peek(text);

  @override
  Future<void> warmUp() => _inner.warmUp();
}
