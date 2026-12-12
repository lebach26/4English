import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../app.dart';
import 'onboarding_share_event.dart';
import 'onboarding_share_state.dart';

/// OB-02 · kết thúc phần Bắt đầu sử dụng (YC-7.1, YC-7.4).
@Injectable()
class OnboardingShareBloc
    extends BaseBloc<OnboardingShareEvent, OnboardingShareState> {
  OnboardingShareBloc(this._settings, this._articles)
      : super(OnboardingShareState()) {
    on<OnboardingSharePageInitiated>(
      _onOnboardingSharePageInitiated,
      transformer: log(),
    );
    on<OnboardingFinished>(_onFinished, transformer: log());
  }

  final SettingsRepository _settings;
  final ArticleRepository _articles;

  FutureOr<void> _onOnboardingSharePageInitiated(
    OnboardingSharePageInitiated event,
    Emitter<OnboardingShareState> emit,
  ) async {}

  /// "Bỏ qua" về Hôm nay; "Thử với bài mẫu" mở thẳng bài mẫu — Back từ bài
  /// mẫu về Hôm nay. Lần mở sau không hỏi lại (YC-7.7).
  Future<void> _onFinished(
    OnboardingFinished event,
    Emitter<OnboardingShareState> emit,
  ) async {
    await runBlocCatching(
      handleLoading: false,
      action: () async {
        await _settings.update((s) => s.copyWith(onboardingDone: true));
        final sample = _articles.byId(SampleArticle.id);
        unawaited(navigator.replaceAll([
          const AppRouteInfo.main(),
          if (event.openSample && sample != null)
            AppRouteInfo.reader(
              articleId: SampleArticle.id,
              via: OpenMethod.sample.wire,
            ),
        ]));
      },
    );
  }
}
