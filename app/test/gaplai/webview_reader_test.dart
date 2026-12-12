import 'package:app/app.dart';
import 'package:app/gaplai/original_page.dart';
import 'package:app/gaplai/webview_reader.dart';
import 'package:app/ui/article_opening/bloc/article_opening_bloc.dart';
import 'package:app/ui/reader_original/bloc/reader_original_bloc.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:resources/resources.dart';

import 'helpers.dart';

// Chế độ đọc từ trang đang hiện trong WebView (như chế độ đọc của trình
// duyệt). Môi trường test không có WebView: phiên "detached" trả HTML giả lập,
// test tự báo trang tải xong.

const _url = 'https://blocked.example/2026/story';
const _id = 'blocked.example/2026/story';

/// HTML trang thật sau khi trình duyệt đã chạy JavaScript (chỉ là khóa tra
/// trong bộ giả lập — nội dung không quan trọng).
const _articleHtml = '<html>ARTICLE</html>';
const _challengeHtml = '<html>CHALLENGE</html>';

const _extracted = ExtractedArticle(
  title: 'A story that only a browser can load',
  paragraphs: [
    'The council approved the plan after a long debate on Tuesday evening.',
    'Work is expected to begin next spring, officials said.',
  ],
  blocks: [
    ContentBlock.text(ContentBlockKind.paragraph, 0),
    ContentBlock.text(ContentBlockKind.paragraph, 1),
  ],
);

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
    ..registerFactory<ReaderOriginalBloc>(ReaderOriginalBloc.new);
}

Future<void> _teardown(WidgetTester tester) async {
  OriginalPageSession.release(_id);
  await tester.pumpWidget(const SizedBox());
  AppFeedback.instance.dismissUndo();
  await tester.pump(const Duration(seconds: 10));
}

void main() {
  setUpAll(loadAppFonts);

  group('EN-01 · bộ tải bị chặn, trang hiện được trong WebView', () {
    Future<(TestEnv, OriginalPageSession)> open(
      WidgetTester tester, {
      required String html,
    }) async {
      usePhoneSize(tester);
      final env = await setUpGaplai();
      env.content
        ..result = const ContentNotReadable(NotReadableReason.accessDenied, 403)
        ..fromHtml[_articleHtml] = const ContentExtracted(_extracted)
        ..fromHtml[_challengeHtml] =
            const ContentNotReadable(NotReadableReason.accessDenied);
      _registerBlocs(env);
      final session = OriginalPageSession.detached(_url, debugHtml: html);
      OriginalPageSession.debugRegister(_id, session);
      await tester.pumpWidget(gaplaiApp(const ArticleOpeningPage(
        url: _url,
        articleId: _id,
        domain: 'blocked.example',
        via: 'paste_link',
      )));
      await tester.pump();
      await tester.pump();

      return (env, session);
    }

    testWidgets('tách được từ trang đã hiện → chế độ đọc, không phải trang gốc',
        (tester) async {
      final (env, session) = await open(tester, html: _articleHtml);

      session.loaded.complete();
      session.pageLoads.value++;
      await tester.pump();
      await tester.pump();

      final saved = env.articles.byId(_id)!;
      expect(saved.display, ArticleDisplay.reader);
      expect(saved.paragraphs, _extracted.paragraphs);
      verify(
        () => env.navigator.replace<Object?>(
          const AppRouteInfo.reader(articleId: _id, via: 'paste_link'),
        ),
      ).called(1);
      verifyNever(
        () => env.navigator.replace<Object?>(
          const AppRouteInfo.readerOriginal(articleId: _id),
        ),
      );
      await _teardown(tester);
    });

    testWidgets(
        'trang đầu là cổng thử thách, trình duyệt tự qua rồi tải lại → chế '
        'độ đọc', (tester) async {
      final (env, session) = await open(tester, html: _challengeHtml);

      session.loaded.complete();
      session.pageLoads.value++;
      await tester.pump();
      await tester.pump();
      verifyNever(() => env.navigator.replace<Object?>(any()));

      // Trang tự tải lại sau khi qua cổng cookie bằng JavaScript.
      session.debugHtml = _articleHtml;
      session.pageLoads.value++;
      await tester.pump();
      await tester.pump();

      expect(env.content.extractedHtml, [_challengeHtml, _articleHtml]);
      verify(
        () => env.navigator.replace<Object?>(
          const AppRouteInfo.reader(articleId: _id, via: 'paste_link'),
        ),
      ).called(1);
      await _teardown(tester);
    });

    testWidgets(
        'thử thách cần người dùng (CAPTCHA) không tự qua → trang gốc để người '
        'dùng tự làm', (tester) async {
      final (env, session) = await open(tester, html: _challengeHtml);

      session.loaded.complete();
      session.pageLoads.value++;
      await tester.pump();
      await tester.pump(const Duration(seconds: 7));

      expect(env.articles.byId(_id)!.display, ArticleDisplay.original);
      verify(
        () => env.navigator.replace<Object?>(
          const AppRouteInfo.readerOriginal(articleId: _id),
        ),
      ).called(1);
      await _teardown(tester);
    });
  });

  group('RD-02 · mời chuyển sang chế độ đọc', () {
    Future<(TestEnv, OriginalPageSession)> openOriginal(
      WidgetTester tester, {
      required String html,
    }) async {
      usePhoneSize(tester);
      final now = DateTime.now();
      final env = await setUpGaplai(articles: [
        Article(
          id: _id,
          url: _url,
          title: 'blocked.example',
          domain: 'blocked.example',
          display: ArticleDisplay.original,
          position: 0.3,
          progress: 0.4,
          openCount: 1,
          firstOpenedAt: now,
          lastReadAt: now,
        ),
      ]);
      env.content
        ..fromHtml[_articleHtml] = const ContentExtracted(_extracted)
        ..fromHtml[_challengeHtml] =
            const ContentNotReadable(NotReadableReason.accessDenied);
      _registerBlocs(env);
      final session = OriginalPageSession.detached(_url, debugHtml: html);
      OriginalPageSession.debugRegister(_id, session);
      await tester.pumpWidget(
        gaplaiApp(const ReaderOriginalPage(articleId: _id)),
      );
      await tester.pump();

      return (env, session);
    }

    testWidgets(
        'người dùng tự qua thử thách ở trang gốc → hiện lời mời; bấm thì '
        'sang chế độ đọc, giữ tiến độ', (tester) async {
      final (env, session) = await openOriginal(tester, html: _challengeHtml);
      session.loaded.complete();
      session.pageLoads.value++;
      await tester.pumpAndSettle();

      // Còn thử thách: dải thông báo hạn chế, không có lời mời.
      expect(find.text(S.current.originalBanner), findsOneWidget);
      expect(find.text(S.current.originalSwitchToReader), findsNothing);

      // Người dùng giải xong, trang tải lại với bài thật.
      session.debugHtml = _articleHtml;
      session.pageLoads.value++;
      await tester.pumpAndSettle();

      expect(find.text(S.current.originalReaderAvailable), findsOneWidget);
      expect(find.text(S.current.originalBanner), findsNothing);

      await tester.tap(find.text(S.current.originalSwitchToReader));
      await tester.pumpAndSettle();

      final article = env.articles.byId(_id)!;
      expect(article.display, ArticleDisplay.reader);
      expect(article.paragraphs, _extracted.paragraphs);
      expect(article.title, _extracted.title);
      expect(article.progress, 0.4);
      verify(
        () => env.navigator.replace<Object?>(
          const AppRouteInfo.reader(articleId: _id),
        ),
      ).called(1);
      await _teardown(tester);
    });

    testWidgets('không tách được: không mời, không tự chuyển', (tester) async {
      final (env, session) =
          await openOriginal(tester, html: '<html>LOGIN WALL</html>');
      session.loaded.complete();
      session.pageLoads.value++;
      await tester.pumpAndSettle();

      expect(find.text(S.current.originalSwitchToReader), findsNothing);
      expect(env.articles.byId(_id)!.display, ArticleDisplay.original);
      verifyNever(() => env.navigator.replace<Object?>(any()));
      await _teardown(tester);
    });
  });

  group('WebViewReader', () {
    test('chuỗi JavaScript: Android trả chuỗi JSON, iOS trả chuỗi trần', () {
      expect(
        OriginalPageSession.decodeJsString(r'"<p>\"Hi\" é</p>"'),
        '<p>"Hi" é</p>',
      );
      expect(OriginalPageSession.decodeJsString('<p>Hi</p>'), '<p>Hi</p>');
      expect(OriginalPageSession.decodeJsString(null), isNull);
      expect(OriginalPageSession.decodeJsString(42), isNull);
    });

    test('không lấy được HTML: không tách được, không gọi bộ tách', () async {
      final env = await setUpGaplai();
      final reader = WebViewReader(content: env.content);

      final result = await reader.extract(OriginalPageSession.detached(_url));

      expect(result, isA<ContentNotReadable>());
      expect(env.content.extractedHtml, isEmpty);
    });
  });
}
