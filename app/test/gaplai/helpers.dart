import 'dart:async';
import 'dart:io';

import 'package:app/app.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:resources/resources.dart';

// ----------------------------------------------------------------- giả lập

class FakeSettingsRepository implements SettingsRepository {
  FakeSettingsRepository([AppSettings? initial])
      : _current = initial ?? const AppSettings(installId: 'test');

  final _controller = StreamController<AppSettings>.broadcast();
  AppSettings _current;

  @override
  AppSettings get current => _current;

  @override
  Stream<AppSettings> watch() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  Future<void> update(AppSettings Function(AppSettings current) change) async {
    _current = change(_current);
    _controller.add(_current);
  }

  @override
  Future<void> recordAppOpen(DateTime now) => update(
        (s) => s.copyWith(
          previousOpenedAt: s.lastOpenedAt ?? now,
          lastOpenedAt: now,
        ),
      );
}

class FakeArticleRepository implements ArticleRepository {
  FakeArticleRepository(List<Article> initial) : _articles = List.of(initial);

  final List<Article> _articles;
  final _controller = StreamController<List<Article>>.broadcast();

  void _emit() => _controller.add(articles);

  @override
  List<Article> get articles =>
      List.of(_articles)..sort((a, b) => b.lastReadAt.compareTo(a.lastReadAt));

  @override
  Stream<List<Article>> watchArticles() async* {
    yield articles;
    yield* _controller.stream;
  }

  @override
  Article? byId(String id) => _articles.where((a) => a.id == id).firstOrNull;

  @override
  Future<Article> open(Article article) async {
    final old = byId(article.id);
    final opened = article.copyWith(
      openCount: (old?.openCount ?? article.openCount) + 1,
    );
    _articles.removeWhere((a) => a.id == article.id);
    _articles.add(opened);
    _emit();

    return opened;
  }

  @override
  Future<Article> saveContent(Article article) async {
    final old = byId(article.id);
    final saved = old == null
        ? article
        : old.copyWith(
            title: article.title,
            paragraphs: article.paragraphs,
            blocks: article.blocks,
            links: article.links,
            display: article.display,
            lastReadAt: article.lastReadAt,
          );
    await _replace(saved);

    return saved;
  }

  /// Đặt lại không tăng số lần mở — cho thao tác ẩn, đổi trạng thái.
  Future<void> _replace(Article article) async {
    _articles.removeWhere((a) => a.id == article.id);
    _articles.add(article);
    _emit();
  }

  @override
  Future<bool> updateProgress(
    String id, {
    required double position,
    required double farthest,
  }) async =>
      false;

  @override
  Future<void> setStatus(String id, ArticleStatus status) async {
    final a = byId(id);
    if (a != null) {
      await _replace(a.copyWith(status: status));
    }
  }

  @override
  Future<void> setHiddenFromContinue(String id, {required bool hidden}) async {
    final a = byId(id);
    if (a != null) {
      await _replace(a.copyWith(hiddenFromContinue: hidden));
    }
  }

  @override
  Future<void> delete(String id) async {
    _articles.removeWhere((a) => a.id == id);
    _emit();
  }

  @override
  Future<void> deleteAll() async {
    _articles.clear();
    _emit();
  }

  @override
  Future<void> purgeLookups(Set<String> articleIds) async {}

  @override
  Future<void> restore(List<Article> articles) async {
    _articles.addAll(articles.where((a) => byId(a.id) == null));
    _emit();
  }

  @override
  Article? continueCandidate(DateTime now) =>
      HomeSummary.continueCandidate(_articles, now);
}

class FakeLearningRepository implements LearningRepository {
  FakeLearningRepository([List<SavedItem> initial = const []])
      : _items = List.of(initial);

  final List<SavedItem> _items;
  final List<ReviewLogEntry> _log = [];
  final _controller = StreamController<List<SavedItem>>.broadcast();
  int lookups = 0;

  void _emit() => _controller.add(items);

  @override
  List<SavedItem> get items => List.unmodifiable(_items);

  @override
  Stream<List<SavedItem>> watchItems() async* {
    yield items;
    yield* _controller.stream;
  }

  @override
  SavedItem? itemById(String id) => _items.where((i) => i.id == id).firstOrNull;

  @override
  SavedItem? itemByLemma(String lemma) =>
      _items.where((i) => i.lemma == lemma).firstOrNull;

  @override
  Future<SaveOutcome> save({
    required DictionaryEntry entry,
    required String surface,
    required String sentence,
    required String sense,
    String? articleId,
    String? articleTitle,
    String? articleUrl,
  }) async {
    final now = DateTime.now();
    final s = SourceSentence(
      id: 's${_items.length}-${sentence.hashCode}',
      surface: surface,
      sentence: sentence,
      sense: sense,
      savedAt: now,
      articleId: articleId,
      articleTitle: articleTitle,
      articleUrl: articleUrl,
    );
    final existing = itemByLemma(entry.lemma);
    if (existing == null) {
      _items.add(SavedItem(
        id: 'i-${entry.lemma}',
        lemma: entry.lemma,
        createdAt: now,
        sentences: [s],
        review: const ReviewScheduler().initial(now),
      ));
      _emit();

      return SaveOutcome.newItem;
    }
    _items[_items.indexOf(existing)] =
        existing.copyWith(sentences: [...existing.sentences, s]);
    _emit();

    return SaveOutcome.addedSentence;
  }

  @override
  Future<void> unsave({required String lemma, required String sentence}) async {
    final existing = itemByLemma(lemma);
    if (existing == null) {
      return;
    }
    final rest =
        existing.sentences.where((s) => s.sentence != sentence).toList();
    if (rest.isEmpty) {
      _items.remove(existing);
    } else {
      _items[_items.indexOf(existing)] = existing.copyWith(sentences: rest);
    }
    _emit();
  }

  @override
  Future<void> deleteItem(String itemId) async {
    _items.removeWhere((i) => i.id == itemId);
    _emit();
  }

  @override
  Future<void> deleteSentence(String itemId, String sentenceId) async {
    final item = itemById(itemId)!;
    _items[_items.indexOf(item)] = item.copyWith(
      sentences: item.sentences.where((s) => s.id != sentenceId).toList(),
    );
    _emit();
  }

  @override
  Future<void> updateSentence(String a, String b, String c) async {}

  @override
  Future<void> restoreItem(SavedItem item) async {
    _items.removeWhere((i) => i.id == item.id);
    _items.add(item);
    _emit();
  }

  @override
  Future<void> recordGrade({
    required String itemId,
    required ReviewSchedule next,
    required bool remembered,
    required CardType cardType,
    required DateTime at,
  }) async {
    final item = itemById(itemId)!;
    _items[_items.indexOf(item)] = item.copyWith(review: next);
    _log.add(ReviewLogEntry(
      id: 'l${_log.length}',
      itemId: itemId,
      cardType: cardType,
      remembered: remembered,
      at: at,
    ));
    _emit();
  }

  @override
  Future<void> undoGrade({
    required String itemId,
    required ReviewSchedule previous,
  }) async {
    final item = itemById(itemId)!;
    _items[_items.indexOf(item)] = item.copyWith(review: previous);
    _log[_log.lastIndexWhere((e) => e.itemId == itemId)] =
        _log.lastWhere((e) => e.itemId == itemId).markUndone();
    _emit();
  }

  @override
  List<ReviewLogEntry> get reviewLog => List.unmodifiable(_log);

  @override
  Future<void> recordLookup({
    required String surface,
    required String lemma,
    required bool found,
    String? articleId,
  }) async =>
      lookups++;

  @override
  int get lookupCount => lookups;
}

class FakeDictionaryRepository implements DictionaryRepository {
  FakeDictionaryRepository(this.entries);

  final Map<String, DictionaryEntry> entries;

  /// Các chữ đã được tra (theo thứ tự) — để kiểm tra tra sẵn khi chạm xuống.
  final List<String> lookedUp = [];
  final Map<String, LookupResult> _done = {};
  int warmUps = 0;

  /// Đặt > 0 để giả lập tra chậm (cache chưa có).
  Duration delay = Duration.zero;

  @override
  Future<LookupResult> lookup(String text) async {
    lookedUp.add(text);
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    final cleaned = const Lemmatizer().normalize(text);
    var result = LookupResult(surface: text.trim());
    for (final c in const Lemmatizer().candidates(text)) {
      final entry = entries[c.lemma];
      if (entry != null) {
        result = LookupResult(surface: cleaned, entry: entry, form: c.form);
        break;
      }
    }
    _done[text.trim()] = result;

    return result;
  }

  @override
  LookupResult? peek(String text) => _done[text.trim()];

  @override
  Future<void> warmUp() async => warmUps++;
}

class FakeTranslationRepository implements TranslationRepository {
  /// Bản dịch theo câu; câu không có trong bảng → lỗi.
  final Map<String, String> answers = {};

  /// Chưa có mô hình trên máy → `modelMissing`.
  bool modelInstalled = true;
  final List<String> requested = [];

  /// Giữ kết quả tới khi test gọi `complete` — thử chạm từ khác khi đang dịch.
  Completer<void>? gate;
  final Map<String, String> _done = {};

  @override
  Future<TranslationResult> translate(String sentence) async {
    requested.add(sentence);
    if (gate != null) {
      await gate!.future;
    }
    if (!modelInstalled) {
      return const TranslationResult.failure(TranslationFailure.modelMissing);
    }
    final text = answers[sentence];
    if (text == null) {
      return const TranslationResult.failure(TranslationFailure.failed);
    }
    _done[sentence] = text;

    return TranslationResult.success(text);
  }

  @override
  String? peek(String sentence) => _done[sentence];
}

class FakeConnectivityRepository implements ConnectivityRepository {
  FakeConnectivityRepository({this.online = true});

  bool online;

  /// Wi-Fi (true) hay dữ liệu di động (false).
  bool unmetered = true;

  @override
  Future<bool> isOnline() async => online;

  @override
  Future<bool> isOnUnmeteredNetwork() async => online && unmetered;

  @override
  Stream<bool> watchOnline() => Stream.value(online);
}

/// Bộ dịch câu giả: mặc định đã sẵn sàng.
class FakeTranslationModelRepository implements TranslationModelRepository {
  TranslationModelState current = TranslationModelState.ready;
  final List<bool> downloads = [];
  int releases = 0;

  /// Kết quả của lần tải; giữ tới khi test gọi `complete` nếu đặt.
  TranslationModelState downloadResult = TranslationModelState.ready;
  Completer<void>? gate;

  /// Gọi sau khi tải xong — test dùng để "cài" mô hình cho bộ dịch giả.
  void Function()? onReady;

  @override
  TranslationModelState get state => current;

  @override
  Stream<TranslationModelState> watch() => Stream.value(current);

  @override
  Future<TranslationModelState> refresh() async => current;

  @override
  Future<TranslationModelState> download({required bool unmeteredOnly}) async {
    downloads.add(unmeteredOnly);
    current = TranslationModelState.downloading;
    if (gate != null) {
      await gate!.future;
    }
    current = downloadResult;
    if (current == TranslationModelState.ready) {
      onReady?.call();
    }

    return current;
  }

  @override
  Future<void> release() async => releases++;
}

/// Ghi lại các sự kiện đã gửi, áp đúng cổng đồng ý như bản thật.
class FakeAnalyticsRepository implements AnalyticsRepository {
  FakeAnalyticsRepository(this._settings);

  final SettingsRepository _settings;
  final List<AnalyticsEvent> events = [];

  List<String> get names => events.map((e) => e.name).toList();

  @override
  Future<void> track(AnalyticsEvent event) async {
    if (_settings.current.hasConsent) {
      events.add(event);
    }
  }

  @override
  Future<void> recordFirstOpen(DateTime at) async {}

  @override
  Future<void> consentGranted({required bool atOnboarding}) async {
    events.add(AnalyticsEvent.consentGranted);
    if (atOnboarding) {
      events.add(AnalyticsEvent.firstOpen);
    }
  }

  @override
  Future<void> consentDeclinedAtOnboarding() async {}

  @override
  Future<void> consentWithdrawn() async => events.clear();

  @override
  Future<void> flush() async {}

  @override
  int get pendingCount => events.length;
}

class FakeDataResetRepository implements DataResetRepository {
  int wipes = 0;

  @override
  Future<void> wipeAll() async => wipes++;
}

class RecordingNavigator extends Mock implements AppNavigator {}

class MockAppBloc extends Mock implements AppBloc {}

/// Tải trang giả: trả [result] (mặc định không tách được → trang gốc).
class FakeArticleContentRepository implements ArticleContentRepository {
  ContentFetchResult result = const ContentNotReadable();
  final List<String> fetched = [];

  /// Giữ kết quả cho tới khi test gọi `complete` — để thử "Mở trang gốc"
  /// trong lúc đang tải.
  Completer<ContentFetchResult>? pending;

  @override
  Future<ContentFetchResult> fetch(String url) {
    fetched.add(url);

    return pending?.future ?? Future.value(result);
  }

  /// Kết quả tách theo HTML của trang đang hiện trong WebView; HTML không có
  /// trong bảng → không tách được.
  final Map<String, ContentFetchResult> fromHtml = {};
  final List<String> extractedHtml = [];

  @override
  Future<ContentFetchResult> extractFromHtml(String html, String url) async {
    extractedHtml.add(html);

    return fromHtml[html] ?? const ContentNotReadable();
  }
}

class FakeRouteInfo extends Fake implements AppRouteInfo {}

// -------------------------------------------------------------- dựng môi trường

/// Dữ liệu mẫu dùng chung cho các test.
class TestData {
  TestData._();

  static final DateTime now = DateTime.now();

  static const negotiate = DictionaryEntry(
    lemma: 'negotiate',
    ipa: '/nɪˈɡoʊʃieɪt/',
    partOfSpeech: 'verb',
    senses: ['thương lượng, đàm phán', 'dàn xếp, giải quyết'],
    example: 'negotiate a contract',
  );

  static SavedItem item(
    String lemma, {
    DateTime? due,
    DateTime? savedAt,
    int step = 0,
    String sense = 'nghĩa',
    String? sentence,
    String? articleId = SampleArticle.id,
  }) {
    final at = savedAt ?? now.subtract(const Duration(days: 6));

    return SavedItem(
      id: 'i-$lemma',
      lemma: lemma,
      createdAt: at,
      ipa: '',
      partOfSpeech: 'verb',
      sentences: [
        SourceSentence(
          id: 's-$lemma',
          surface: lemma,
          sentence: sentence ?? 'Employees now $lemma their working hours.',
          sense: sense,
          savedAt: at,
          articleId: articleId,
          articleTitle: SampleArticle.title,
          articleUrl: SampleArticle.url,
        ),
      ],
      review: ReviewSchedule(
        dueAt: due ?? now.subtract(const Duration(days: 1)),
        step: step,
        lastIntervalDays: 1,
      ),
    );
  }
}

/// Các repository giả đang đăng ký — test đọc lại để kiểm tra.
class TestEnv {
  TestEnv({
    required this.settings,
    required this.articles,
    required this.learning,
    required this.dictionary,
    required this.connectivity,
    required this.navigator,
    required this.analytics,
    required this.content,
    required this.translation,
  });

  final FakeAnalyticsRepository analytics;
  final FakeArticleContentRepository content;
  final FakeTranslationRepository translation;
  final FakeTranslationModelRepository models =
      FakeTranslationModelRepository();

  final FakeSettingsRepository settings;
  final FakeArticleRepository articles;
  final FakeLearningRepository learning;
  final FakeDictionaryRepository dictionary;
  final FakeConnectivityRepository connectivity;
  final RecordingNavigator navigator;
}

bool _fontsLoaded = false;

/// Nạp phông thật của app để ảnh chụp và đo chữ giống máy thật.
Future<void> loadAppFonts() async {
  if (_fontsLoaded) {
    return;
  }
  _fontsLoaded = true;
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      final bytes = File('assets/fonts/$f').readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  await load('BeVietnamPro', [
    'BeVietnamPro/BeVietnamPro-Regular.ttf',
    'BeVietnamPro/BeVietnamPro-Medium.ttf',
    'BeVietnamPro/BeVietnamPro-SemiBold.ttf',
    'BeVietnamPro/BeVietnamPro-Bold.ttf',
  ]);
  await load('Literata', [
    'Literata/Literata-Regular.ttf',
    'Literata/Literata-SemiBold.ttf',
    'Literata/Literata-Italic.ttf',
  ]);
  await load('NotoSans', ['NotoSans/NotoSans-Regular.ttf']);
  // Biểu tượng Lucide (AppIcons): phông nằm trong gói lucide_icons_flutter.
  final pubCache = Platform.environment['PUB_CACHE'] ??
      '${Platform.environment['LOCALAPPDATA']}/Pub/Cache';
  final lucide = File(
    '$pubCache/hosted/pub.dev/lucide_icons_flutter-3.1.25/assets/lucide.ttf',
  );
  if (lucide.existsSync()) {
    final loader = FontLoader('packages/lucide_icons_flutter/Lucide')
      ..addFont(Future.value(ByteData.view(lucide.readAsBytesSync().buffer)));
    await loader.load();
  }
}

/// Đăng ký giả lập vào GetIt và nạp chữ tiếng Việt.
Future<TestEnv> setUpGaplai({
  AppSettings? settings,
  List<Article>? articles,
  List<SavedItem> items = const [],
  Map<String, DictionaryEntry>? dictionary,
  bool online = true,
}) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('vi');
  await S.load(const Locale('vi'));
  registerFallbackValue(FakeRouteInfo());

  final getIt = GetIt.instance;
  await getIt.reset();

  final settingsRepo = FakeSettingsRepository(
    settings ?? const AppSettings(installId: 'test', onboardingDone: true),
  );
  final env = TestEnv(
    settings: settingsRepo,
    articles: FakeArticleRepository(
      articles ?? [SampleArticle.create(TestData.now)],
    ),
    learning: FakeLearningRepository(items),
    dictionary: FakeDictionaryRepository(
      dictionary ?? {'negotiate': TestData.negotiate},
    ),
    connectivity: FakeConnectivityRepository(online: online),
    navigator: RecordingNavigator(),
    analytics: FakeAnalyticsRepository(settingsRepo),
    content: FakeArticleContentRepository(),
    translation: FakeTranslationRepository(),
  );

  when(() => env.navigator.push<Object?>(any())).thenAnswer((_) async => null);
  when(() => env.navigator.replace<Object?>(any()))
      .thenAnswer((_) async => null);
  when(() => env.navigator.replaceAll(any())).thenAnswer((_) async {});
  when(() => env.navigator.pop<Object?>(result: any(named: 'result')))
      .thenAnswer((_) async => true);
  when(() => env.navigator.popUntilRoot()).thenReturn(null);

  getIt
    ..registerSingleton<SettingsRepository>(env.settings)
    ..registerSingleton<ArticleRepository>(env.articles)
    ..registerSingleton<LearningRepository>(env.learning)
    ..registerSingleton<DictionaryRepository>(env.dictionary)
    ..registerSingleton<ConnectivityRepository>(env.connectivity)
    ..registerSingleton<TranslationRepository>(env.translation)
    ..registerSingleton<TranslationModelRepository>(env.models)
    ..registerSingleton<DataResetRepository>(FakeDataResetRepository())
    ..registerSingleton<AnalyticsRepository>(env.analytics)
    ..registerSingleton<ArticleContentRepository>(env.content)
    ..registerSingleton<AppNavigator>(env.navigator)
    ..registerSingleton<AppBloc>(MockAppBloc())
    ..registerFactory<CommonBloc>(CommonBloc.new);

  return env;
}

/// Cỡ màn điện thoại (390 × 844, iPhone 14) cho các test dựng màn.
void usePhoneSize(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(1170, 2532)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Bọc một màn trong MaterialApp có theme, chữ tiếng Việt và thang chữ của app.
Widget gaplaiApp(Widget child, {Brightness brightness = Brightness.light}) {
  return MaterialApp(
    theme: AppThemes.light,
    darkTheme: AppThemes.dark,
    themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
    locale: const Locale('vi'),
    supportedLocales: S.delegate.supportedLocales,
    localizationsDelegates: const [
      S.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    debugShowCheckedModeBanner: false,
    home: child,
  );
}
