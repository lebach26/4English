import 'package:app/app.dart';
import 'package:app/ui/onboarding_consent/bloc/onboarding_consent_bloc.dart';
import 'package:app/ui/reader/bloc/reader_bloc.dart';
import 'package:app/ui/review/bloc/review_bloc.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:resources/resources.dart';

import 'helpers.dart';

void _registerBlocs(TestEnv env) {
  GetIt.instance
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

Future<void> _teardown(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  AppFeedback.instance.dismissUndo();
  await tester.pump(const Duration(seconds: 10));
}

void main() {
  setUpAll(loadAppFonts);

  group('RD-01 + LK-01 · đọc, tra, lưu', () {
    testWidgets('chạm từ: bảng tra đúng từ; Lưu ghi vào Sổ từ (YC-2.1, 4.1)', (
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
      _registerBlocs(env);

      await tester.pumpWidget(
        gaplaiApp(const ReaderPage(articleId: SampleArticle.id)),
      );
      await tester.pumpAndSettle();

      await tester.tapOnText(find.textRange.ofSubstring('negotiate'));
      await tester.pumpAndSettle();

      // Nghĩa thật của từ được chạm, nghĩa đầu chọn sẵn.
      expect(find.text('thương lượng, đàm phán'), findsOneWidget);
      expect(find.text(TestData.negotiate.ipa), findsOneWidget);
      // Mỗi lần mở bảng tra đều được ghi (YC-2.12).
      expect(env.learning.lookups, 1);

      // Chọn nghĩa thứ hai rồi Lưu (nội dung cuộn trong bảng tra).
      await tester.ensureVisible(find.text('dàn xếp, giải quyết'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('dàn xếp, giải quyết'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.current.lookupSave));
      await tester.pumpAndSettle();

      final item = env.learning.itemByLemma('negotiate')!;
      expect(item.sentences.single.sense, 'dàn xếp, giải quyết');
      expect(
        item.sentences.single.sentence,
        'Employees now negotiate their working hours with managers, and most '
        'prefer a flexible schedule.',
      );
      expect(item.sentences.single.articleId, SampleArticle.id);
      // Ngay sau khi lưu: "Sẽ gặp lại từ ngày mai", KHÔNG có "Đã lưu … trước"
      // (UX-007).
      expect(find.text(S.current.lookupJustSaved), findsOneWidget);
      expect(find.textContaining('trước ·'), findsNothing);
      expect(find.text(S.current.lookupSaved), findsOneWidget);

      // Chạm "Đã lưu" lần nữa là bỏ lưu (YC-4.6).
      await tester.tap(find.text(S.current.lookupSaved));
      await tester.pumpAndSettle();
      expect(env.learning.itemByLemma('negotiate'), isNull);
      await _teardown(tester);
    });

    testWidgets('từ chưa có: báo, không có nút Lưu, Dịch câu là nút đặc', (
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
      _registerBlocs(env);

      await tester.pumpWidget(
        gaplaiApp(const ReaderPage(articleId: SampleArticle.id)),
      );
      await tester.pumpAndSettle();
      await tester.tapOnText(find.textRange.ofSubstring('Employees'));
      await tester.pumpAndSettle();

      expect(find.text(S.current.lookupNotInDict), findsNothing);
      // "Employees" viết hoa, không có trong từ điển: có thể là tên riêng.
      expect(find.text(S.current.lookupProperNoun), findsOneWidget);
      expect(find.text(S.current.lookupSave), findsNothing);

      // Dịch câu chưa có bộ dịch: lỗi nằm trong khung, không làm hỏng bảng.
      await tester.tap(find.text(S.current.commonTranslate));
      await tester.pumpAndSettle();
      expect(find.text(S.current.lookupTranslateError), findsOneWidget);
      await _teardown(tester);
    });

    testWidgets('từ đã lưu được tô cả ở dạng chia (YC-2.10)', (tester) async {
      usePhoneSize(tester);
      final env = await setUpGaplai(
        settings: const AppSettings(
          installId: 't',
          onboardingDone: true,
          coachMarkSeen: true,
        ),
        items: [TestData.item('roll out'), TestData.item('reluctant')],
      );
      _registerBlocs(env);

      await tester.pumpWidget(
        gaplaiApp(const ReaderPage(articleId: SampleArticle.id)),
      );
      await tester.pumpAndSettle();

      final highlighted = <String>[];
      for (final widget in tester.widgetList<RichText>(find.byType(RichText))) {
        widget.text.visitChildren((span) {
          if (span is TextSpan &&
              span.text != null &&
              span.style?.decoration == TextDecoration.underline) {
            highlighted.add(span.text!);
          }

          return true;
        });
      }
      expect(highlighted, containsAll(['rolled', 'out', 'reluctant']));
      await _teardown(tester);
    });

    testWidgets('gợi ý tại chỗ chỉ ở bài mẫu, tắt khi chạm, chỉ một lần', (
      tester,
    ) async {
      usePhoneSize(tester);
      final env = await setUpGaplai();
      _registerBlocs(env);

      await tester.pumpWidget(
        gaplaiApp(const ReaderPage(articleId: SampleArticle.id)),
      );
      await tester.pumpAndSettle();
      expect(find.text(S.current.coachTapWord), findsOneWidget);

      await tester.tapAt(const Offset(200, 200));
      await tester.pumpAndSettle();
      expect(find.text(S.current.coachTapWord), findsNothing);
      expect(env.settings.current.coachMarkSeen, isTrue);
      await _teardown(tester);
    });

    testWidgets('đổi cỡ chữ ở Cài đặt hiển thị: bài đổi ngay (YC-1.11)', (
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
      _registerBlocs(env);

      await tester.pumpWidget(
        gaplaiApp(const ReaderPage(articleId: SampleArticle.id)),
      );
      await tester.pumpAndSettle();
      // Cỡ chữ của chữ bài (Literata), đọc từ span đầu tiên có cỡ.
      double bodySize() {
        final paragraph =
            tester.widgetList<RichText>(find.byType(RichText)).firstWhere(
                  (t) => t.text.toPlainText().startsWith('Five years'),
                );
        double? size;
        paragraph.text.visitChildren((span) {
          if (span is TextSpan &&
              span.text != null &&
              span.style?.fontSize != null) {
            size = span.style!.fontSize;

            return false;
          }

          return true;
        });

        return size!;
      }

      expect(bodySize(), 18);
      await env.settings.update(
        (s) => s.copyWith(display: s.display.copyWith(fontSize: 22)),
      );
      await tester.pumpAndSettle();
      expect(bodySize(), 22);
      await _teardown(tester);
    });
  });

  group('RV-01 · Gặp lại', () {
    testWidgets('Chưa nhớ đưa thẻ quay lại; Hoàn tác về mặt sau; xong → RV-02',
        (tester) async {
      usePhoneSize(tester);
      final env = await setUpGaplai(items: [
        TestData.item('negotiate',
            due: DateTime.now().subtract(const Duration(days: 3))),
        TestData.item('reluctant'),
      ]);
      _registerBlocs(env);

      await tester.pumpWidget(gaplaiApp(const ReviewPage()));
      await tester.pumpAndSettle();
      expect(find.text(S.current.rvRemaining(2)), findsOneWidget);

      // Lật thẻ rồi chấm Chưa nhớ: từ quay lại, số còn lại không giảm.
      await tester.tap(find.text(S.current.rvFlip));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.current.rvForgot));
      await tester.pumpAndSettle();
      expect(find.text(S.current.rvRemaining(2)), findsOneWidget);
      expect(find.text(S.current.rvSnackForgot), findsOneWidget);
      expect(env.learning.reviewLog.single.remembered, isFalse);

      // Hoàn tác: lịch về như cũ, thẻ hiện lại ở mặt sau để chấm lại.
      await tester.tap(find.text(S.current.commonUndo));
      await tester.pumpAndSettle();
      expect(env.learning.reviewLog.single.undone, isTrue);
      expect(find.text(S.current.rvRemembered), findsOneWidget);

      // Nhớ cả hai: lượt xong, thay bằng RV-02.
      await tester.tap(find.text(S.current.rvRemembered));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.current.rvFlip));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.current.rvRemembered));
      await tester.pumpAndSettle();

      verify(
        () => env.navigator.replace<Object?>(const AppRouteInfo.reviewDone()),
      ).called(1);
      expect(ReviewFlow.instance.session!.rememberedItemIds, hasLength(2));
      await _teardown(tester);
    });
  });

  group('OB-01 · đồng ý', () {
    testWidgets(
        'Không đồng ý vẫn ghi bản ghi kèm thời điểm, phiên bản (YC-6.3)',
        (tester) async {
      usePhoneSize(tester);
      final env = await setUpGaplai(
        settings: const AppSettings(installId: 't'),
      );
      _registerBlocs(env);

      await tester.pumpWidget(gaplaiApp(const OnboardingConsentPage()));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.current.ob1Decline));
      await tester.pumpAndSettle();

      final consent = env.settings.current.consent!;
      expect(consent.granted, isFalse);
      expect(consent.policyVersion, PolicyInfo.version);
      verify(
        () => env.navigator.push<Object?>(const AppRouteInfo.onboardingShare()),
      ).called(1);
      await _teardown(tester);
    });
  });
}
