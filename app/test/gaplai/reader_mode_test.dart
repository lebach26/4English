import 'dart:async';

import 'package:app/app.dart';
import 'package:app/gaplai/original_page.dart';
import 'package:app/ui/article_opening/bloc/article_opening_bloc.dart';
import 'package:app/ui/popups/lookup_sheet_view.dart';
import 'package:app/ui/reader/bloc/reader_bloc.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:resources/resources.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'helpers.dart';

void _registerBlocs(TestEnv env) {
  GetIt.instance
    ..registerFactory<ArticleOpeningBloc>(
      () => ArticleOpeningBloc(
        env.articles,
        env.content,
        env.analytics,
        env.connectivity,
      ),
    )
    ..registerFactory<ReaderBloc>(
      () => ReaderBloc(
        env.articles,
        env.learning,
        env.settings,
        env.analytics,
      ),
    );
}

Future<void> _teardown(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  AppFeedback.instance.dismissUndo();
  await tester.pump(const Duration(seconds: 10));
}

const _url = 'https://news.example/2026/office';
const _id = 'news.example/2026/office';

/// Bài đã tách sẵn, đủ các khối của YC-1.5a.
const _extracted = ExtractedArticle(
  title: 'Cities rethink the office',
  paragraphs: [
    'City planners negotiate with landlords about empty towers today.',
    'What changed',
    'Convert floors to flats.',
    'The question is how teams decide when to meet.',
    'City',
    'Lisbon',
  ],
  blocks: [
    ContentBlock.text(ContentBlockKind.paragraph, 0),
    ContentBlock.text(ContentBlockKind.heading, 1, level: 2),
    ContentBlock.text(ContentBlockKind.listItem, 2, ordinal: 1),
    ContentBlock.text(ContentBlockKind.quote, 3),
    ContentBlock.code('convert();'),
    ContentBlock.table([
      [4],
      [5],
    ]),
    ContentBlock.image(
      'https://news.example/img/tower.jpg',
      caption: 'An empty tower.',
      width: 1200,
      height: 800,
    ),
    ContentBlock.embed(EmbedKind.video),
  ],
  links: [
    TextLink(
      paragraph: 0,
      start: 45,
      end: 57,
      href: 'https://news.example/topics/towers',
    ),
  ],
);

Article _stored(DateTime now, {bool withContent = true}) => Article(
      id: _id,
      url: _url,
      title: _extracted.title,
      domain: 'news.example',
      paragraphs: withContent ? _extracted.paragraphs : const [],
      blocks: withContent ? _extracted.blocks : const [],
      links: withContent ? _extracted.links : const [],
      origin: 'paste_link',
      openCount: 1,
      firstOpenedAt: now,
      lastReadAt: now,
    );

void main() {
  setUpAll(loadAppFonts);

  group('EN-01 · mở link ở chế độ đọc (YC-1.5, YC-1.6, YC-1.7)', () {
    Future<TestEnv> openPage(
      WidgetTester tester, {
      required ContentFetchResult result,
      List<Article>? articles,
      bool online = true,
      OriginalPageSession? session,
    }) async {
      usePhoneSize(tester);
      final env = await setUpGaplai(articles: articles, online: online);
      if (session != null) {
        OriginalPageSession.debugRegister(_id, session);
      }
      env.content.result = result;
      _registerBlocs(env);
      await tester.pumpWidget(gaplaiApp(const ArticleOpeningPage(
        url: _url,
        articleId: _id,
        domain: 'news.example',
        via: 'paste_link',
      )));
      await tester.pump();
      await tester.pump();

      return env;
    }

    testWidgets('tách được: ghi phần chữ vào máy rồi thay bằng RD-01', (
      tester,
    ) async {
      final env = await openPage(
        tester,
        result: const ContentExtracted(_extracted),
      );

      final saved = env.articles.byId(_id)!;
      expect(saved.display, ArticleDisplay.reader);
      expect(saved.paragraphs, _extracted.paragraphs);
      expect(saved.blocks, hasLength(_extracted.blocks.length));
      expect(saved.origin, 'paste_link');
      // RD-01 mới tăng số lần mở và gửi `article_opened`.
      expect(saved.openCount, 0);
      verify(
        () => env.navigator.replace<Object?>(
          const AppRouteInfo.reader(articleId: _id, via: 'paste_link'),
        ),
      ).called(1);
      expect(env.content.fetched, [_url]);
      await _teardown(tester);
    });

    testWidgets('PDF, video: báo chưa hỗ trợ, không ghi lịch sử', (
      tester,
    ) async {
      final env = await openPage(
        tester,
        result: const ContentUnsupported('PDF'),
      );

      expect(find.text(S.current.linkErrorUnsupported('PDF')), findsOneWidget);
      expect(env.articles.byId(_id), isNull);
      verifyNever(() => env.navigator.replace<Object?>(any()));
      await _teardown(tester);
    });

    testWidgets('mất mạng: báo và Thử lại tải lại trang', (tester) async {
      final env = await openPage(
        tester,
        result: const ContentLoadFailed(),
        online: false,
      );

      expect(find.text(S.current.linkErrorOffline), findsOneWidget);
      verifyNever(() => env.navigator.replace<Object?>(any()));

      env.content.result = const ContentExtracted(_extracted);
      await tester.tap(find.text(S.current.commonRetry));
      await tester.pump();
      await tester.pump();

      expect(env.content.fetched, hasLength(2));
      verify(
        () => env.navigator.replace<Object?>(
          const AppRouteInfo.reader(articleId: _id, via: 'paste_link'),
        ),
      ).called(1);
      await _teardown(tester);
    });

    testWidgets(
        'bộ tải lỗi mà máy còn mạng (BBC: hết giờ kết nối): KHÔNG báo mất '
        'mạng, chuyển sang trang gốc', (tester) async {
      final session = OriginalPageSession.detached(_url);
      final env = await openPage(
        tester,
        result: const ContentLoadFailed(isTimeout: true),
        session: session,
      );

      expect(find.text(S.current.linkErrorOffline), findsNothing);
      session.loaded.complete();
      await tester.pump();
      await tester.pump();

      verify(
        () => env.navigator.replace<Object?>(
          const AppRouteInfo.readerOriginal(articleId: _id),
        ),
      ).called(1);
      expect(env.articles.byId(_id)!.display, ArticleDisplay.original);
      OriginalPageSession.release(_id);
      await _teardown(tester);
    });

    testWidgets(
        'trang bị chặn (403, thử thách chống bot): trang gốc, không báo lỗi '
        'giả', (tester) async {
      final session = OriginalPageSession.detached(_url);
      final env = await openPage(
        tester,
        result: const ContentNotReadable(NotReadableReason.accessDenied, 403),
        session: session,
      );
      session.loaded.complete();
      await tester.pump();
      await tester.pump();

      verify(
        () => env.navigator.replace<Object?>(
          const AppRouteInfo.readerOriginal(articleId: _id),
        ),
      ).called(1);
      OriginalPageSession.release(_id);
      await _teardown(tester);
    });

    for (final (name, type, online, message, hasRetry) in [
      (
        'trang gốc cũng lỗi, còn mạng: "không phản hồi", có Thử lại và '
            'trình duyệt',
        WebResourceErrorType.connect,
        true,
        () => S.current.openErrorUnreachable,
        true,
      ),
      (
        'lỗi chứng chỉ (Sky Sports qua bộ lọc mạng): "không an toàn", '
            'không Thử lại',
        WebResourceErrorType.failedSslHandshake,
        true,
        () => S.current.openErrorInsecure,
        false,
      ),
      (
        'trang gốc lỗi vì mất mạng: "không có mạng"',
        WebResourceErrorType.hostLookup,
        false,
        () => S.current.linkErrorOffline,
        true,
      ),
    ]) {
      testWidgets(name, (tester) async {
        final session = OriginalPageSession.detached(_url);
        final env = await openPage(
          tester,
          result: const ContentNotReadable(NotReadableReason.insecure),
          session: session,
        );
        env.connectivity.online = online;
        session
          ..errorType = type
          ..failed.value = true;
        await tester.pump();
        await tester.pump();

        expect(find.text(message()), findsOneWidget);
        expect(
          find.text(S.current.commonRetry),
          hasRetry ? findsOneWidget : findsNothing,
        );
        expect(
          find.text(S.current.openErrorInBrowser),
          online ? findsOneWidget : findsNothing,
        );
        verifyNever(() => env.navigator.replace<Object?>(any()));
        OriginalPageSession.release(_id);
        await _teardown(tester);
      });
    }

    testWidgets('bài đã có: "Đang mở lại bài…", giữ vị trí đọc (YC-10.6)', (
      tester,
    ) async {
      usePhoneSize(tester);
      final now = DateTime.now();
      final env = await setUpGaplai(articles: [
        _stored(now, withContent: false).copyWith(position: 0.4),
      ]);
      env.content.pending = Completer();
      _registerBlocs(env);

      await tester.pumpWidget(gaplaiApp(const ArticleOpeningPage(
        url: _url,
        articleId: _id,
        domain: 'news.example',
        via: 'history',
      )));
      await tester.pump();
      expect(find.text(S.current.loadingReopen), findsOneWidget);

      env.content.pending!.complete(const ContentExtracted(_extracted));
      await tester.pump();
      await tester.pump();

      final article = env.articles.byId(_id)!;
      expect(article.hasContent, isTrue);
      expect(article.position, 0.4);
      expect(article.openCount, 1);
      await _teardown(tester);
    });

    testWidgets('link chuẩn trùng bài đã có: mở lại bài đó (YC-10.4)', (
      tester,
    ) async {
      final now = DateTime.now();
      const canonical = ExtractedArticle(
        title: 'Cities rethink the office',
        paragraphs: ['One paragraph of the story.'],
        blocks: [ContentBlock.text(ContentBlockKind.paragraph, 0)],
        canonicalUrl: 'https://news.example/canonical-office',
      );
      final env = await openPage(
        tester,
        result: const ContentExtracted(canonical),
        articles: [
          Article(
            id: 'news.example/canonical-office',
            url: 'https://news.example/canonical-office',
            title: 'Cities rethink the office',
            domain: 'news.example',
            firstOpenedAt: now,
            lastReadAt: now,
            position: 0.3,
          ),
        ],
      );

      expect(env.articles.byId(_id), isNull);
      expect(
        env.articles.byId('news.example/canonical-office')!.position,
        0.3,
      );
      verify(
        () => env.navigator.replace<Object?>(
          const AppRouteInfo.reader(
            articleId: 'news.example/canonical-office',
            via: 'paste_link',
          ),
        ),
      ).called(1);
      await _teardown(tester);
    });
  });

  group('RD-01 · các khối của chế độ đọc (YC-1.5a)', () {
    testWidgets(
        'hiện tiêu đề phụ, danh sách, trích dẫn, mã, bảng, ảnh lỗi, '
        'dòng thay video', (tester) async {
      usePhoneSize(tester);
      final env = await setUpGaplai(articles: [_stored(DateTime.now())]);
      _registerBlocs(env);

      await tester.pumpWidget(gaplaiApp(const ReaderPage(articleId: _id)));
      await tester.pumpAndSettle();

      expect(find.text('Cities rethink the office'), findsOneWidget);
      expect(find.textContaining('What changed', findRichText: true),
          findsOneWidget);
      expect(find.text('1.'), findsOneWidget);
      expect(find.textContaining('Convert floors', findRichText: true),
          findsOneWidget);
      expect(find.text('convert();'), findsOneWidget);
      expect(find.textContaining('Lisbon', findRichText: true), findsOneWidget);
      expect(find.text('An empty tower.'), findsOneWidget);
      expect(
        find.text(S.current.embedHidden('Video')),
        findsOneWidget,
      );
      expect(find.text(S.current.embedOpenOriginal), findsOneWidget);

      // Ảnh không tải được trong môi trường test (không có mạng): khung nét
      // đứt kèm lời báo, cùng tỉ lệ 3:2 nên bài không bị xô.
      await tester.scrollUntilVisible(
        find.byType(ReaderImage),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text(S.current.imageOffline), findsOneWidget);
      final frame = tester.getSize(find.byType(AspectRatio).first);
      expect(frame.width / frame.height, closeTo(1.5, 0.01));
      await _teardown(tester);
    });

    testWidgets('chạm chữ trong liên kết: tra, có nút "Mở liên kết"', (
      tester,
    ) async {
      usePhoneSize(tester);
      final env = await setUpGaplai(articles: [_stored(DateTime.now())]);
      _registerBlocs(env);

      await tester.pumpWidget(gaplaiApp(const ReaderPage(articleId: _id)));
      await tester.pumpAndSettle();

      await tester.tapOnText(find.textRange.ofSubstring('towers'));
      await tester.pumpAndSettle();
      expect(find.text(S.current.lookupOpenLink), findsOneWidget);

      // Từ ngoài liên kết: không có nút. Chạm ra ngoài để đóng bảng trước.
      await tester.tapAt(const Offset(200, 80));
      await tester.pumpAndSettle();
      await tester.tapOnText(find.textRange.ofSubstring('negotiate'));
      await tester.pumpAndSettle();
      expect(find.text(S.current.lookupOpenLink), findsNothing);
      await _teardown(tester);
    });

    testWidgets('chữ trong ô bảng tra được như đoạn văn', (tester) async {
      usePhoneSize(tester);
      final env = await setUpGaplai(
        articles: [_stored(DateTime.now())],
        dictionary: {
          'lisbon': const DictionaryEntry(
            lemma: 'Lisbon',
            senses: ['thủ đô Bồ Đào Nha'],
          ),
        },
      );
      _registerBlocs(env);

      await tester.pumpWidget(gaplaiApp(const ReaderPage(articleId: _id)));
      await tester.pumpAndSettle();
      // Đưa ô ra giữa màn, xa thanh trên và mép dưới.
      await Scrollable.ensureVisible(
        tester.element(find.textContaining('Lisbon', findRichText: true)),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tapOnText(find.textRange.ofSubstring('Lisbon'));
      await tester.pumpAndSettle();

      expect(env.analytics.events, isEmpty);
      expect(find.byType(LookupPanel), findsOneWidget);
      await _teardown(tester);
    });
  });

  group('Mở lại bài từ Lịch sử (YC-10.6)', () {
    test('phần chữ đã bị bỏ và mất mạng: báo rõ, không mở màn', () async {
      final env = await setUpGaplai(online: false);
      final launcher = ArticleLauncher();

      await launcher.openArticle(_stored(DateTime.now(), withContent: false));

      expect(AppFeedback.instance.toast.value, S.current.articleReopenOffline);
      verifyNever(() => env.navigator.push<Object?>(any()));
    });

    test('phần chữ đã bị bỏ, có mạng: tải lại qua EN-01', () async {
      final env = await setUpGaplai();
      final launcher = ArticleLauncher();

      await launcher.openArticle(
        _stored(DateTime.now(), withContent: false),
        via: OpenMethod.history,
      );

      verify(
        () => env.navigator.push<Object?>(
          const AppRouteInfo.articleOpening(
            url: _url,
            articleId: _id,
            domain: 'news.example',
            via: 'history',
          ),
        ),
      ).called(1);
    });

    test('còn phần chữ: mở thẳng RD-01 kể cả khi mất mạng (YC-1.9)', () async {
      final env = await setUpGaplai(online: false);
      final launcher = ArticleLauncher();

      await launcher.openArticle(_stored(DateTime.now()));

      verify(
        () => env.navigator.push<Object?>(
          const AppRouteInfo.reader(articleId: _id),
        ),
      ).called(1);
    });
  });
}
