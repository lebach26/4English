import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:resources/resources.dart';

import '../../app.dart';
import 'bloc/onboarding_share_bloc.dart';
import 'bloc/onboarding_share_event.dart';

/// OB-02 · Hướng dẫn mở bài
///
/// Khuôn B. High-fidelity 0.8, OB-02:
///
/// > Bỏ qua ở góc trên, nhỏ: tôn trọng người đã biết cách dùng. Chuyển
/// > Android, iPhone: hình và các bước đổi theo nền tảng. Hình duy nhất của
/// > Bản 0: bảng Chia sẻ thu nhỏ, Gaplai có vòng đỏ. Ba bước đánh số, mỗi bước
/// > bắt đầu bằng động từ đậm. Lối giúp khi ứng dụng bị ẩn trong bảng Chia sẻ
/// > (YC-7.3).
@RoutePage()
class OnboardingSharePage extends StatefulWidget {
  const OnboardingSharePage({super.key});

  @override
  State<OnboardingSharePage> createState() => _OnboardingSharePageState();
}

class _OnboardingSharePageState
    extends BasePageState<OnboardingSharePage, OnboardingShareBloc> {
  bool _isAndroid = true;

  @override
  void initState() {
    super.initState();
    bloc.add(const OnboardingSharePageInitiated());
  }

  @override
  Widget buildPage(BuildContext context) {
    final colors = context.colors;

    return PushScaffold(
      leading: AppIconButton(
        icon: AppIcons.back,
        onTap: () => navigator.pop(),
        semanticsLabel: S.current.a11yBack,
      ),
      actions: [
        AppButton.text(
          label: S.current.ob2Skip,
          onPressed: () => bloc.add(const OnboardingFinished(openSample: false)),
        ),
      ],
      bottomBar: AppGutter(
        vertical: AppSpace.s4,
        child: AppButton.primary(
          label: S.current.ob2TrySample,
          onPressed: () => bloc.add(const OnboardingFinished(openSample: true)),
          isExpanded: true,
        ),
      ),
      child: Semantics(
        label: S.current.ob2A11y,
        child: SingleChildScrollView(
          child: AppGutter(
            vertical: AppSpace.s4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  S.current.ob2Title,
                  style: AppType.display.copyWith(color: colors.ink),
                ),
                const SizedBox(height: AppSpace.s3),
                Text(
                  S.current.ob2Body,
                  style: AppType.bodyS.copyWith(color: colors.ink2),
                ),
                const SizedBox(height: AppSpace.s5),
                Semantics(
                  label: S.current.ob2PlatformA11y,
                  child: Row(
                    children: [
                      AppFilterChip(
                        label: S.current.ob2TabAndroid,
                        isSelected: _isAndroid,
                        onTap: () => setState(() => _isAndroid = true),
                      ),
                      const SizedBox(width: AppSpace.s2),
                      AppFilterChip(
                        label: S.current.ob2TabIos,
                        isSelected: !_isAndroid,
                        onTap: () => setState(() => _isAndroid = false),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.s5),
                const _ShareSheetIllustration(),
                const SizedBox(height: AppSpace.s5),
                _Step(index: 1, text: S.current.ob2Step1),
                _Step(
                  index: 2,
                  text: _isAndroid
                      ? S.current.ob2AndroidStep2
                      : S.current.ob2IosStep2,
                ),
                _Step(
                  index: 3,
                  text: _isAndroid
                      ? S.current.ob2AndroidStep3
                      : S.current.ob2IosStep3,
                ),
                if (_isAndroid) ...[
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    S.current.ob2AndroidTip,
                    style: AppType.caption.copyWith(color: colors.ink2),
                  ),
                ],
                const SizedBox(height: AppSpace.s4),
                Text(
                  S.current.ob2Missing,
                  style: AppType.label.copyWith(color: colors.ink),
                ),
                const SizedBox(height: AppSpace.s1),
                Text(
                  _isAndroid
                      ? S.current.ob2MissingAndroid
                      : S.current.ob2MissingIos,
                  style: AppType.caption.copyWith(color: colors.ink2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

}

/// Hình duy nhất của Bản 0: bảng Chia sẻ thu nhỏ, Gaplai có vòng đỏ; ứng dụng
/// khác chỉ là ô xám, KHÔNG vẽ logo thương hiệu.
class _ShareSheetIllustration extends StatelessWidget {
  const _ShareSheetIllustration();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      label: S.current.ob2IllustrationA11y,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpace.s4),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < 4; i++)
              Container(
                width: AppSize.buttonSm,
                height: AppSize.buttonSm,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: i == 1 ? colors.accent : colors.rule,
                  borderRadius:
                      BorderRadius.circular(AppSize.buttonSm * 0.28),
                  border: i == 1
                      ? Border.all(color: colors.accent, width: AppBorder.mark)
                      : null,
                ),
                child: i == 1
                    ? Text(
                        'G',
                        style:
                            AppType.label.copyWith(color: colors.onAccent),
                      )
                    : null,
              ),
          ],
        ),
      ),
    );
  }
}

/// Một bước đánh số; chữ của bước bắt đầu bằng động từ.
class _Step extends StatelessWidget {
  const _Step({required this.index, required this.text});

  final int index;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: AppSize.iconS + AppSpace.s1,
            height: AppSize.iconS + AppSpace.s1,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.surface,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$index',
              style: AppType.caption.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.s3),
          Expanded(
            child: Text(
              text,
              style: AppType.bodyS.copyWith(color: colors.ink),
            ),
          ),
        ],
      ),
    );
  }
}
