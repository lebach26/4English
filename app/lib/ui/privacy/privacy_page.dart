import 'package:auto_route/auto_route.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:resources/resources.dart';

import '../../app.dart';
import 'bloc/privacy_bloc.dart';
import 'bloc/privacy_event.dart';

/// ST-02 · Quyền riêng tư và dữ liệu
///
/// Khuôn B. High-fidelity 0.8, ST-02:
///
/// > Công tắc ngay hàng đầu: rút hoặc cho đồng ý bằng một chạm (YC-6.4). Dòng
/// > xác nhận thời điểm và phiên bản chính sách, khớp với bản ghi đồng ý
/// > (YC-6.3). Ba hàng "Trên máy / Gửi đi khi đồng ý / Không bao giờ gửi" thay
/// > cho đoạn văn. Cảnh báo mất dữ liệu đi kèm cách khắc phục ngay bên dưới.
@RoutePage()
class PrivacyPage extends StatefulWidget {
  const PrivacyPage({super.key});

  @override
  State<PrivacyPage> createState() => _PrivacyPageState();
}

class _PrivacyPageState extends BasePageState<PrivacyPage, PrivacyBloc> {
  final _settings = GetIt.instance.get<SettingsRepository>();
  final _analytics = GetIt.instance.get<AnalyticsRepository>();

  /// Rút hoặc cho đồng ý bằng một chạm (YC-6.4). Bản ghi mới giữ thời điểm và
  /// phiên bản chính sách (YC-6.3). Rút đồng ý không gửi sự kiện nào (#85).
  Future<void> _setConsent(bool granted) async {
    final now = DateTime.now();
    await _settings.update(
      (s) => s.copyWith(
        consent: ConsentRecord(
          granted: granted,
          at: now,
          policyVersion: PolicyInfo.version,
        ),
        consentWithdrawnAt: granted ? null : now,
      ),
    );
    // Bật lại: consent_changed. Rút: không gửi gì, xóa hàng đợi (YC-6.4).
    if (granted) {
      await _analytics.consentGranted(atOnboarding: false);
    } else {
      await _analytics.consentWithdrawn();
    }
    AppFeedback.instance.showToast(
      granted ? S.current.privacyOnToast : S.current.privacyOffToast,
    );
  }

  /// Dòng xác nhận khớp với bản ghi đồng ý.
  String _consentLine(AppSettings settings) {
    final consent = settings.consent;
    if (consent != null && consent.granted) {
      return S.current.privacyConsentOn(
        GaplaiFormat.dateFull(consent.at),
        consent.policyVersion,
      );
    }
    final withdrawn = settings.consentWithdrawnAt;
    if (withdrawn != null) {
      return S.current
          .privacyConsentWithdrawn(GaplaiFormat.dateFull(withdrawn));
    }

    return S.current.privacyConsentOff(PolicyInfo.version);
  }

  @override
  void initState() {
    super.initState();
    bloc.add(const PrivacyPageInitiated());
  }

  @override
  Widget buildPage(BuildContext context) {
    final colors = context.colors;

    return PushScaffold(
      title: S.current.privacyTitle,
      leading: AppIconButton(
        icon: AppIcons.back,
        onTap: () => navigator.pop(),
        semanticsLabel: S.current.a11yBack,
      ),
      child: StreamBuilder<AppSettings>(
        stream: _settings.watch(),
        initialData: _settings.current,
        builder: (context, snapshot) {
          final settings = snapshot.data ?? _settings.current;

          return _buildBody(colors, settings);
        },
      ),
    );
  }

  Widget _buildBody(AppColors colors, AppSettings settings) {
    return SingleChildScrollView(
      child: AppGutter(
        vertical: AppSpace.s4,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SettingsGroup(
              rows: [
                SettingsRow(
                  label: S.current.privacyToggle,
                  trailing: Switch.adaptive(
                    value: settings.hasConsent,
                    activeColor: colors.accent,
                    onChanged: _setConsent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s2),
            Text(
              S.current.privacyToggleBody,
              style: AppType.callout.copyWith(color: colors.ink2),
            ),
            const SizedBox(height: AppSpace.s2),
            // Dòng xác nhận khớp với bản ghi đồng ý.
            Text(
              _consentLine(settings),
              style: AppType.caption.copyWith(color: colors.ink2),
            ),
            const SizedBox(height: AppSpace.s7),
            Text(
              S.current.privacyWhereHeader,
              style: AppType.label.copyWith(color: colors.ink),
            ),
            const SizedBox(height: AppSpace.s2),
            InfoRow(
              icon: AppIcons.device,
              label: S.current.privacyOnDevice,
              body: S.current.privacyOnDeviceBody,
            ),
            InfoRow(
              icon: AppIcons.chart,
              label: S.current.privacySent,
              body: S.current.privacySentBody,
            ),
            InfoRow(
              icon: AppIcons.ban,
              label: S.current.privacyNever,
              body: S.current.privacyNeverBody,
            ),
            const SizedBox(height: AppSpace.s7),
            // Cảnh báo mất dữ liệu kèm cách khắc phục ngay bên dưới.
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(
                          AppIcons.alert,
                          size: AppSize.iconS,
                          color: colors.ink2,
                        ),
                      ),
                      const SizedBox(width: AppSpace.s2),
                      Expanded(
                        child: Text(
                          S.current.privacyLossTitle,
                          style: AppType.label.copyWith(color: colors.ink),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s1),
                  Text(
                    S.current.privacyLossBody,
                    style: AppType.callout.copyWith(color: colors.ink2),
                  ),
                  const SizedBox(height: AppSpace.s3),
                  AppButton.secondary(
                    label: S.current.settingsExport,
                    onPressed: () => VocabExport().run(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s6),
          ],
        ),
      ),
    );
  }
}
