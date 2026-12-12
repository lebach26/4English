import 'package:app/app.dart';
import 'package:app/ui/onboarding_consent/bloc/onboarding_consent_bloc.dart';
import 'package:app/ui/reader/bloc/reader_bloc.dart';
import 'package:app/ui/review/bloc/review_bloc.dart';
import 'package:app/ui/today/bloc/today_bloc.dart';
import 'package:app/ui/today/today_tab.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:resources/resources.dart';

import 'helpers.dart';

void _registerBlocs(TestEnv env) {
  GetIt.instance
    ..registerFactory<ReaderBloc>(() => ReaderBloc(
          env.articles,
          env.learning,
          env.settings,
          env.analytics,
        ))
    ..registerFactory<ReviewBloc>(ReviewBloc.new)
    ..registerFactory<TodayBloc>(() => TodayBloc(
          env.settings,
          env.articles,
          env.learning,
          env.connectivity,
        ))
    ..registerFactory<OnboardingConsentBloc>(
      () => OnboardingConsentBloc(env.settings, env.analytics),
    );
}

Future<void> _teardown(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  AppFeedback.instance.dismissUndo();
  await tester.pump(const Duration(seconds: 10));
}

AppSettings _consented({bool coachMarkSeen = true}) => AppSettings(
      installId: 't',
      onboardingDone: true,
      coachMarkSeen: coachMarkSeen,
      consent: ConsentRecord(
        granted: true,
        at: DateTime(2026, 10, 1),
        policyVersion: '1.1',
      ),
    );

void main() {
  setUpAll(loadAppFonts);

  testWidgets('chưa đồng ý: mở bài và tra từ không phát sự kiện nào (YC-9.1)',
      (tester) async {
    usePhoneSize(tester);
    final env = await setUpGaplai(
      settings: const AppSettings(
        installId: 't',
        onboardingDone: true,
        coachMarkSeen: true,
      ),
    );
    _registerBlocs(env);

    await tester.pumpWidget(gaplaiApp(const ReaderPage(
      articleId: SampleArticle.id,
      via: 'continue_card',
    )));
    await tester.pumpAndSettle();
    await tester.tapOnText(find.textRange.ofSubstring('negotiate'));
    await tester.pumpAndSettle();

    expect(env.analytics.events, isEmpty);
    await _teardown(tester);
  });

  testWidgets(
      'đọc, tra, lưu: article_opened (lần đầu theo nguồn), word_looked_up, '
      'item_saved', (tester) async {
    usePhoneSize(tester);
    final env = await setUpGaplai(settings: _consented());
    _registerBlocs(env);

    await tester.pumpWidget(gaplaiApp(const ReaderPage(
      articleId: SampleArticle.id,
      via: 'continue_card',
    )));
    await tester.pumpAndSettle();

    // Lần mở đầu của bài mẫu: method là cách bài vào ứng dụng (sample).
    final opened = env.analytics.events.single;
    expect(opened.name, 'article_opened');
    expect(opened.properties, {
      'method': 'sample',
      'display': 'reader',
      'open_index': '1',
    });

    await tester.tapOnText(find.textRange.ofSubstring('negotiate'));
    await tester.pumpAndSettle();
    expect(env.analytics.events.last.properties, {
      'in_dictionary': true,
      'source': 'in_article',
      'highlighted': false,
      'kind': 'word',
    });

    await tester.ensureVisible(find.text('dàn xếp, giải quyết'));
    await tester.tap(find.text('dàn xếp, giải quyết'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.current.lookupSave));
    await tester.pumpAndSettle();
    expect(env.analytics.events.last.name, 'item_saved');
    expect(env.analytics.events.last.properties, {
      'save_type': 'new_item',
      'kind': 'word',
      'sense': 'changed',
    });

    // Bỏ lưu: không có sự kiện.
    final count = env.analytics.events.length;
    await tester.tap(find.text(S.current.lookupSaved));
    await tester.pumpAndSettle();
    expect(env.analytics.events, hasLength(count));
    await _teardown(tester);
  });

  testWidgets('mở lại lần hai: method là chỗ chạm, open_index 2', (
    tester,
  ) async {
    usePhoneSize(tester);
    final env = await setUpGaplai(
      settings: _consented(),
      articles: [SampleArticle.create(TestData.now).copyWith(openCount: 1)],
    );
    _registerBlocs(env);

    await tester.pumpWidget(gaplaiApp(const ReaderPage(
      articleId: SampleArticle.id,
      via: 'history',
    )));
    await tester.pumpAndSettle();

    expect(env.analytics.events.single.properties, {
      'method': 'history',
      'display': 'reader',
      'open_index': '2',
    });
    await _teardown(tester);
  });

  testWidgets(
      'Gặp lại: review_started, card_answered, card_undone, '
      'review_completed', (tester) async {
    usePhoneSize(tester);
    final env = await setUpGaplai(
      settings: _consented(),
      items: [TestData.item('negotiate')],
    );
    _registerBlocs(env);

    await tester
        .pumpWidget(gaplaiApp(const ReviewPage(source: 'finish_block')));
    await tester.pumpAndSettle();
    expect(env.analytics.events.single.properties, {
      'card_count': 1,
      'source': 'finish_block',
      'returning': false,
    });

    await tester.tap(find.text(S.current.rvFlip));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.current.rvForgot));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.current.commonUndo));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.current.rvRemembered));
    await tester.pumpAndSettle();

    expect(env.analytics.names, [
      'review_started',
      'card_answered',
      'card_undone',
      'card_answered',
      'review_completed',
    ]);
    expect(env.analytics.events.last.properties, {
      'cards_reviewed': 1,
      'cards_remembered': 1,
    });
    await _teardown(tester);
  });

  testWidgets('OB-01 Đồng ý: consent_changed rồi first_open', (tester) async {
    usePhoneSize(tester);
    final env = await setUpGaplai(settings: const AppSettings(installId: 't'));
    _registerBlocs(env);

    await tester.pumpWidget(gaplaiApp(const OnboardingConsentPage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.current.ob1Agree));
    await tester.pumpAndSettle();

    expect(env.analytics.names, ['consent_changed', 'first_open']);
    await _teardown(tester);
  });

  testWidgets('continue_dismissed chỉ gửi khi hết giờ Hoàn tác', (
    tester,
  ) async {
    usePhoneSize(tester);
    final env = await setUpGaplai(
      settings: _consented(),
      articles: [
        SampleArticle.create(TestData.now)
            .copyWith(progress: 0.47, hasBeenRead: true),
      ],
    );
    _registerBlocs(env);

    await tester.pumpWidget(gaplaiApp(const Scaffold(body: TodayTab())));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(S.current.continueMoreA11y));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.current.continueMenuDismiss));
    await tester.pumpAndSettle();
    expect(env.analytics.events, isEmpty);

    await tester.pump(const Duration(seconds: 6));
    expect(env.analytics.events.single.properties, {'progress_bucket': '40'});
    await _teardown(tester);
  });
}
