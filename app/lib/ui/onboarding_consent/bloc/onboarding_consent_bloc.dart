import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../app.dart';
import 'onboarding_consent_event.dart';
import 'onboarding_consent_state.dart';

/// OB-01 · ghi lựa chọn đồng ý (YC-6.1–6.3, #87).
///
/// Cùng một sự đồng ý áp dụng cho sự kiện sử dụng và báo cáo lỗi. Bản ghi giữ
/// lựa chọn, thời điểm và phiên bản chính sách để kiểm chứng được.
@Injectable()
class OnboardingConsentBloc
    extends BaseBloc<OnboardingConsentEvent, OnboardingConsentState> {
  OnboardingConsentBloc(this._settings, this._analytics)
      : super(OnboardingConsentState()) {
    on<OnboardingConsentPageInitiated>(
      _onOnboardingConsentPageInitiated,
      transformer: log(),
    );
    on<ConsentChosen>(_onConsentChosen, transformer: log());
  }

  final SettingsRepository _settings;
  final AnalyticsRepository _analytics;

  FutureOr<void> _onOnboardingConsentPageInitiated(
    OnboardingConsentPageInitiated event,
    Emitter<OnboardingConsentState> emit,
  ) async {}

  Future<void> _onConsentChosen(
    ConsentChosen event,
    Emitter<OnboardingConsentState> emit,
  ) async {
    await runBlocCatching(
      handleLoading: false,
      action: () async {
        final now = DateTime.now();
        await _settings.update(
          (s) => s.copyWith(
            consent: ConsentRecord(
              granted: event.granted,
              at: now,
              policyVersion: PolicyInfo.version,
            ),
          ),
        );
        // Đồng ý: consent_changed rồi first_open với thời điểm gốc. Không
        // đồng ý: bỏ bản ghi first_open, không gửi gì (YC-9.1, #87).
        if (event.granted) {
          await _analytics.consentGranted(atOnboarding: true);
        } else {
          await _analytics.consentDeclinedAtOnboarding();
        }
        // Không chờ: Future của push chỉ xong khi OB-02 đóng.
        unawaited(navigator.push(const AppRouteInfo.onboardingShare()));
      },
    );
  }
}
