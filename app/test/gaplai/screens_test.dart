import 'package:app/app.dart';
import 'package:app/ui/history/bloc/history_bloc.dart';
import 'package:app/ui/history/history_tab.dart';
import 'package:app/ui/onboarding_consent/bloc/onboarding_consent_bloc.dart';
import 'package:app/ui/reader/bloc/reader_bloc.dart';
import 'package:app/ui/review/bloc/review_bloc.dart';
import 'package:app/ui/today/bloc/today_bloc.dart';
import 'package:app/ui/today/today_tab.dart';
import 'package:app/ui/vocab_book/bloc/vocab_book_bloc.dart';
import 'package:app/ui/vocab_book/vocab_book_tab.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:resources/resources.dart';

import 'helpers.dart';

void _registerBlocs(TestEnv env) {
  GetIt.instance
    ..registerFactory<TodayBloc>(() => TodayBloc(
          env.settings,
          env.articles,
          env.learning,
          env.connectivity,
        ))
    ..registerFactory<VocabBookBloc>(
      () => VocabBookBloc(env.learning, env.settings),
    )
    ..registerFactory<HistoryBloc>(
      () => HistoryBloc(env.articles, env.learning),
    )
    ..registerFactory<ReaderBloc>(
      () => ReaderBloc(
        env.articles,
        env.learning,
        env.settings,
        env.analytics,
      ),
    )
    ..registerFactory<ReviewBloc>(ReviewBloc.new)
    ..registerFactory<OnboardingConsentBloc>(
      () => OnboardingConsentBloc(env.settings, env.analytics),
    );
}

/// Gỡ màn để đóng BLoC và hủy các bộ đếm giờ trước khi test kết thúc.
Future<void> _teardown(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  AppFeedback.instance.dismissUndo();
  await tester.pump(const Duration(seconds: 10));
}

void main() {
  setUpAll(loadAppFonts);

  group('HM-01 · Hôm nay', () {
    testWidgets('người mới: bài mẫu ở thẻ Đọc tiếp, chưa có khối Gặp lại', (
      tester,
    ) async {
      usePhoneSize(tester);
      final env = await setUpGaplai();
      _registerBlocs(env);

      await tester.pumpWidget(gaplaiApp(const Scaffold(body: TodayTab())));
      await tester.pumpAndSettle();

      expect(find.text(SampleArticle.title), findsOneWidget);
      expect(find.text(S.current.continueStart), findsOneWidget);
      expect(find.text(S.current.homeNewUserCard), findsOneWidget);
      // Không chào "quay lại" khi chưa vắng (YC-8.10).
      expect(find.textContaining('Chào bạn quay lại'), findsNothing);
      await _teardown(tester);
    });

    testWidgets('khối Gặp lại đếm số từ của lượt, tối đa 20 (YC-5.14)', (
      tester,
    ) async {
      usePhoneSize(tester);
      final env = await setUpGaplai(items: [
        for (var i = 0; i < 25; i++) TestData.item('word$i'),
      ]);
      _registerBlocs(env);

      await tester.pumpWidget(gaplaiApp(const Scaffold(body: TodayTab())));
      await tester.pumpAndSettle();

      expect(find.text(S.current.reviewTitle(20)), findsOneWidget);
      // Không có con số tồn đọng (YC-8.7).
      expect(find.textContaining('25'), findsNothing);
      await _teardown(tester);
    });

    testWidgets('vắng từ 3 ngày: lời chào và lượt đầu tối đa 10 từ', (
      tester,
    ) async {
      usePhoneSize(tester);
      final now = DateTime.now();
      final env = await setUpGaplai(
        settings: AppSettings(
          installId: 't',
          onboardingDone: true,
          previousOpenedAt: now.subtract(const Duration(days: 5)),
          lastOpenedAt: now,
        ),
        items: [for (var i = 0; i < 15; i++) TestData.item('w$i')],
      );
      _registerBlocs(env);

      await tester.pumpWidget(gaplaiApp(const Scaffold(body: TodayTab())));
      await tester.pumpAndSettle();

      expect(find.textContaining('Chào bạn quay lại'), findsOneWidget);
      expect(find.text(S.current.reviewTitle(10)), findsOneWidget);
      await _teardown(tester);
    });

    testWidgets('"Không đọc tiếp bài này" bỏ bài khỏi thẻ, có Hoàn tác', (
      tester,
    ) async {
      usePhoneSize(tester);
      final env = await setUpGaplai();
      _registerBlocs(env);

      await tester.pumpWidget(gaplaiApp(const Scaffold(body: TodayTab())));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(S.current.continueMoreA11y));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.current.continueMenuDismiss));
      await tester.pumpAndSettle();

      expect(env.articles.byId(SampleArticle.id)!.hiddenFromContinue, isTrue);
      expect(find.text(S.current.homeInviteTitle), findsOneWidget);
      expect(
        AppFeedback.instance.undo.value!.message,
        S.current.continueDismissedSnack,
      );

      AppFeedback.instance.performUndo();
      await tester.pumpAndSettle();
      expect(env.articles.byId(SampleArticle.id)!.hiddenFromContinue, isFalse);
      await _teardown(tester);
    });

    testWidgets('"Mở bài nhanh" là ô dán link: ô nằm trên Hôm nay (YC-8.6)', (
      tester,
    ) async {
      usePhoneSize(tester);
      final env = await setUpGaplai(
        settings: const AppSettings(
          installId: 't',
          onboardingDone: true,
          quickOpen: QuickOpenMode.field,
        ),
      );
      _registerBlocs(env);

      await tester.pumpWidget(gaplaiApp(const Scaffold(body: TodayTab())));
      await tester.pumpAndSettle();

      expect(find.byType(LinkInput), findsOneWidget);
      await _teardown(tester);
    });

    testWidgets('ô dán link báo lỗi ngay dưới ô khi không phải link (YC-1.3)', (
      tester,
    ) async {
      usePhoneSize(tester);
      final env = await setUpGaplai(
        settings: const AppSettings(
          installId: 't',
          onboardingDone: true,
          quickOpen: QuickOpenMode.field,
        ),
      );
      _registerBlocs(env);

      await tester.pumpWidget(gaplaiApp(const Scaffold(body: TodayTab())));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'không phải link');
      await tester.testTextInput.receiveAction(TextInputAction.go);
      await tester.pumpAndSettle();

      expect(find.text(S.current.linkErrorInvalid), findsOneWidget);
      verifyNever(() => env.navigator.push<Object?>(any()));

      // Link PDF: chưa hỗ trợ (YC-1.7).
      await tester.tap(find.text(S.current.linkClear));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'https://a.example/x.pdf');
      await tester.testTextInput.receiveAction(TextInputAction.go);
      await tester.pumpAndSettle();
      expect(find.text(S.current.linkErrorUnsupported('PDF')), findsOneWidget);

      // Link đúng: mở EN-01.
      await tester.tap(find.text(S.current.linkClear));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField),
        'https://news.example/story?utm_source=x',
      );
      await tester.testTextInput.receiveAction(TextInputAction.go);
      await tester.pumpAndSettle();
      final pushed = verify(() => env.navigator.push<Object?>(captureAny()))
          .captured
          .last as AppRouteInfo;
      expect(
        pushed,
        const AppRouteInfo.articleOpening(
          url: 'https://news.example/story?utm_source=x',
          articleId: 'news.example/story',
          domain: 'news.example',
          via: 'paste_link',
        ),
      );
      // Nút nổi thu chữ sau lần đầu tự mở bài (#61).
      expect(env.settings.current.hasOpenedOwnArticle, isTrue);
      await _teardown(tester);
    });

    testWidgets('mất mạng: báo tại ô, không chuyển màn', (tester) async {
      usePhoneSize(tester);
      final env = await setUpGaplai(
        online: false,
        settings: const AppSettings(
          installId: 't',
          onboardingDone: true,
          quickOpen: QuickOpenMode.field,
        ),
      );
      _registerBlocs(env);

      await tester.pumpWidget(gaplaiApp(const Scaffold(body: TodayTab())));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'https://a.example/b');
      await tester.testTextInput.receiveAction(TextInputAction.go);
      await tester.pumpAndSettle();

      expect(find.text(S.current.linkErrorOffline), findsOneWidget);
      expect(find.text(S.current.commonOffline), findsOneWidget);
      await _teardown(tester);
    });
  });

  group('VB-01 · Sổ từ', () {
    testWidgets('tìm thấy theo từ; không thấy thì báo; A–Z bỏ nhóm', (
      tester,
    ) async {
      usePhoneSize(tester);
      final env = await setUpGaplai(items: [
        TestData.item('negotiate'),
        TestData.item('reluctant'),
      ]);
      _registerBlocs(env);

      await tester.pumpWidget(gaplaiApp(const Scaffold(body: VocabBookTab())));
      await tester.pumpAndSettle();
      expect(find.text('negotiate'), findsOneWidget);
      expect(find.text('reluctant'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'nego');
      await tester.pumpAndSettle();
      expect(find.text('negotiate'), findsOneWidget);
      expect(find.text('reluctant'), findsNothing);
      expect(find.text(S.current.vocabNoResult('nego')), findsNothing);

      await tester.enterText(find.byType(TextField), 'xyz');
      await tester.pumpAndSettle();
      expect(find.text(S.current.vocabNoResult('xyz')), findsOneWidget);

      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();
      expect(find.text(S.current.groupThisWeek), findsOneWidget);
      await tester.tap(find.text(S.current.vocabSortAz));
      await tester.pumpAndSettle();
      expect(env.settings.current.vocabSort, VocabSort.az);
      expect(find.text(S.current.groupThisWeek), findsNothing);
      await _teardown(tester);
    });

    testWidgets('Sổ từ trống: không có ô tìm và bộ sắp xếp', (tester) async {
      usePhoneSize(tester);
      final env = await setUpGaplai();
      _registerBlocs(env);

      await tester.pumpWidget(gaplaiApp(const Scaffold(body: VocabBookTab())));
      await tester.pumpAndSettle();

      expect(find.text(S.current.vocabEmptyTitle), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      await _teardown(tester);
    });
  });

  group('HS-01 · Lịch sử', () {
    testWidgets('lọc Đã đọc xong; trống theo bộ lọc; xóa toàn bộ có Hoàn tác', (
      tester,
    ) async {
      usePhoneSize(tester);
      final env = await setUpGaplai();
      _registerBlocs(env);

      await tester.pumpWidget(gaplaiApp(const Scaffold(body: HistoryTab())));
      await tester.pumpAndSettle();
      expect(find.text(SampleArticle.title), findsOneWidget);

      await tester.tap(find.text(S.current.filterDone).first);
      await tester.pumpAndSettle();
      expect(find.text(S.current.historyEmptyDoneTitle), findsOneWidget);

      await tester.tap(find.text(S.current.filterAll));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(S.current.historyMoreA11y));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.current.historyClearAll));
      await tester.pumpAndSettle();
      expect(env.articles.articles, isEmpty);
      expect(find.text(S.current.historyEmptyTitle), findsOneWidget);

      AppFeedback.instance.performUndo();
      await tester.pumpAndSettle();
      expect(env.articles.articles, hasLength(1));
      await _teardown(tester);
    });
  });
}
