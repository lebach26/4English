import 'package:auto_route/auto_route.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:resources/resources.dart';

import '../../app.dart';
import 'bloc/onboarding_consent_bloc.dart';
import 'bloc/onboarding_consent_event.dart';

/// OB-01 · Giới thiệu và xin đồng ý
///
/// Khuôn B (màn đẩy vào), không thanh dưới.
///
/// High-fidelity 0.8, OB-01:
///
/// > Biểu tượng và tên ứng dụng ngay đầu: người mới biết mình đang ở đâu.
/// > Tiêu đề 29/700, nói giá trị trước khi xin bất cứ điều gì. Câu mẫu có dấu
/// > tô và nghĩa: thấy ngay sản phẩm làm gì, gặp chữ ký thị giác lần đầu. Ba ý
/// > về dữ liệu; phần đậm để lướt. Hai nút trung tính cùng cỡ, KHÔNG nút nào
/// > màu đỏ: không dồn người dùng đồng ý (YC-6.1).
@RoutePage()
class OnboardingConsentPage extends StatefulWidget {
  const OnboardingConsentPage({super.key});

  @override
  State<OnboardingConsentPage> createState() => _OnboardingConsentPageState();
}

class _OnboardingConsentPageState
    extends BasePageState<OnboardingConsentPage, OnboardingConsentBloc> {
  @override
  void initState() {
    super.initState();
    bloc.add(const OnboardingConsentPageInitiated());
  }

  @override
  Widget buildPage(BuildContext context) {
    final colors = context.colors;

    return PushScaffold(
      showTopBar: false,
      bottomBar: AppGutter(
        vertical: AppSpace.s4,
        child: Column(
          children: [
            // Hai nút TRUNG TÍNH cùng cỡ: không nút nào màu đỏ.
            AppButton.neutral(
              label: S.current.ob1Agree,
              onPressed: () => bloc.add(const ConsentChosen(granted: true)),
              isExpanded: true,
            ),
            const SizedBox(height: AppSpace.s2),
            AppButton.neutral(
              label: S.current.ob1Decline,
              onPressed: () => bloc.add(const ConsentChosen(granted: false)),
              isExpanded: true,
            ),
            const SizedBox(height: AppSpace.s2),
            AppButton.text(
              label: S.current.ob1Policy,
              onPressed: () => navigator.push(const AppRouteInfo.policy()),
            ),
          ],
        ),
      ),
      child: Semantics(
        label: S.current.ob1A11y,
        child: SingleChildScrollView(
          child: AppGutter(
            vertical: AppSpace.s7,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _AppMark(),
                const SizedBox(height: AppSpace.s6),
                Text(
                  S.current.ob1Headline,
                  style: AppType.display.copyWith(color: colors.ink),
                ),
                const SizedBox(height: AppSpace.s6),
                // Câu mẫu có dấu tô: gặp chữ ký thị giác lần đầu.
                const IllustrationSentence(
                  text: _sampleSentence,
                  highlight: _sampleWord,
                ),
                const SizedBox(height: AppSpace.s1),
                Text(
                  _sampleGloss,
                  style: AppType.callout.copyWith(color: colors.ink2),
                ),
                const SizedBox(height: AppSpace.s7),
                _DataPoint(
                  title: S.current.ob1LocalTitle,
                  body: S.current.ob1LocalBody,
                ),
                _DataPoint(
                  title: S.current.ob1ConsentTitle,
                  body: S.current.ob1ConsentBody,
                ),
                _DataPoint(body: S.current.ob1ConsentNote),
                const SizedBox(height: AppSpace.s4),
                Semantics(
                  label: S.current.obStepA11y(1),
                  child: const _StepDots(current: 0, total: 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Câu mẫu có dấu tô và nghĩa của high-fidelity OB-01 — hình minh họa bằng
  /// chữ, không phải dữ liệu của người dùng.
  static const _sampleSentence =
      'Employees now negotiate their working hours with managers.';
  static const _sampleWord = 'negotiate';
  static const _sampleGloss = 'thương lượng, đàm phán';
}

/// Biểu tượng và tên ứng dụng. Biểu tượng thật còn chờ chốt tên (P1-6), nên
/// chỗ này dùng ô chữ cái cùng cách với ô chữ cái của nguồn bài.
class _AppMark extends StatelessWidget {
  const _AppMark();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      children: [
        Container(
          width: AppSize.buttonSm,
          height: AppSize.buttonSm,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.accent,
            borderRadius: BorderRadius.circular(AppSize.buttonSm * 0.28),
          ),
          child: Text(
            'G',
            style: AppType.titleS.copyWith(color: colors.onAccent),
          ),
        ),
        const SizedBox(width: AppSpace.s3),
        Text(
          'Gaplai',
          style: AppType.titleS.copyWith(color: colors.ink),
        ),
      ],
    );
  }
}

/// Một ý về dữ liệu: phần đậm để lướt, phần thường để đọc kỹ.
class _DataPoint extends StatelessWidget {
  const _DataPoint({required this.body, this.title});

  final String body;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: AppType.bodyStrong.copyWith(color: colors.ink),
            ),
            const SizedBox(height: AppSpace.s1),
          ],
          Text(
            body,
            style: AppType.bodyS.copyWith(color: colors.ink2),
          ),
        ],
      ),
    );
  }
}

/// Chấm bước của màn mở đầu.
class _StepDots extends StatelessWidget {
  const _StepDots({required this.current, required this.total});

  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      children: [
        for (var i = 0; i < total; i++)
          Padding(
            padding: const EdgeInsets.only(right: AppSpace.s1),
            child: Container(
              width: i == current ? AppSpace.s5 : AppSpace.s2,
              height: AppSpace.s2,
              decoration: BoxDecoration(
                color: i == current ? colors.accent : colors.rule,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
          ),
      ],
    );
  }
}
