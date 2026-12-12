import 'package:auto_route/auto_route.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get_it/get_it.dart';
import 'package:resources/resources.dart';
import 'package:shared/shared.dart';

import '../app.dart';

class MyApp extends StatefulWidget {
  const MyApp({required this.initialResource, super.key});

  final LoadInitialResourceOutput initialResource;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends BasePageState<MyApp, AppBloc>
    with WidgetsBindingObserver {
  final _appRouter = GetIt.instance.get<AppRouter>();
  final _settings = GetIt.instance.get<SettingsRepository>();
  final _articles = GetIt.instance.get<ArticleRepository>();
  final _analytics = GetIt.instance.get<AnalyticsRepository>();

  /// Quay lại trong khoảng này thì mở thẳng bài đang đọc (YC-8.8, đề xuất).
  static const Duration _resumeWindow = Duration(minutes: 30);

  @override
  bool get isAppWidget => true;

  @override
  void initState() {
    super.initState();
    bloc.add(const AppInitiated());
    WidgetsBinding.instance.addObserver(this);
    final now = DateTime.now();
    // Lần mở đầu tiên: ghi thời điểm trên máy; chỉ gửi nếu đồng ý ở OB-01.
    if (!_settings.current.onboardingDone) {
      _analytics.recordFirstOpen(now);
    }
    _settings.recordAppOpen(now);
    PronunciationService.instance.onPlayed =
        () => _analytics.track(AnalyticsEvent.audioPlayed());
    _analytics.flush();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Mở lại ứng dụng từ nền cũng là một lần mở — để biết người dùng đã vắng
  /// từ 3 ngày chưa (YC-5.9, YC-8.10).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _settings.recordAppOpen(DateTime.now());
      // Gửi các sự kiện còn chờ khi mất mạng (YC-9.3).
      _analytics.flush();
    }
  }

  @override
  Widget buildPage(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(DeviceConstants.designDeviceWidth,
          DeviceConstants.designDeviceHeight),
      builder: (context, _) => BlocBuilder<AppBloc, AppState>(
        buildWhen: (previous, current) =>
            previous.languageCode != current.languageCode,
        builder: (context, state) {
          return MaterialApp.router(
            builder: (context, child) {
              final MediaQueryData data = MediaQuery.of(context);

              // Gaplai tôn trọng cỡ chữ hệ thống tới 200% (NFR-10), KHÔNG tắt
              // như trước. Thang riêng [AppTextScaler] nén chữ lớn lại theo
              // công thức của Hệ thống thiết kế 0.3.1, đặt một lần ở gốc.
              return MediaQuery(
                data: data.copyWith(
                  textScaler: AppTextScaler(
                    factor: (data.textScaler.scale(100) / 100).clamp(1.0, 2.0),
                  ),
                ),
                child: Stack(
                  children: [
                    child ?? const SizedBox.shrink(),
                    // Thông báo nhanh nổi trên mọi màn (AppToast).
                    const Positioned(
                      left: AppSize.gutter,
                      right: AppSize.gutter,
                      bottom: AppSize.nav + AppSpace.s9,
                      child: SafeArea(top: false, child: ToastHost()),
                    ),
                  ],
                ),
              );
            },
            routerDelegate: _appRouter.delegate(
              deepLinkBuilder: (deepLink) => DeepLink(_initialRoutes()),
              navigatorObservers: () => [AppNavigatorObserver()],
            ),
            routeInformationParser: _appRouter.defaultRouteParser(),
            title: UiConstants.materialAppTitle,
            color: UiConstants.taskMenuMaterialAppColor,
            // Theo chế độ sáng/tối của hệ thống (NFR-10). Màn đọc có nền riêng
            // chỉnh ở RD-03.
            themeMode: ThemeMode.system,
            theme: AppThemes.light,
            darkTheme: AppThemes.dark,
            debugShowCheckedModeBanner: false,
            // Sản phẩm chỉ có tiếng Việt (NFR-10).
            locale: const Locale('vi'),
            supportedLocales: S.delegate.supportedLocales,
            localizationsDelegates: const [
              S.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
          );
        },
      ),
    );
  }

  /// Màn mở đầu:
  /// - Chưa qua phần Bắt đầu sử dụng → OB-01 (YC-6.1, YC-7.1).
  /// - Vừa rời màn đọc (chuyển ứng dụng, khóa máy, bị hệ điều hành tắt) dưới
  ///   30 phút → mở thẳng bài đó, Back về Hôm nay (YC-8.8).
  /// - Còn lại → Hôm nay.
  List<PageRouteInfo> _initialRoutes() {
    final settings = _settings.current;
    if (!settings.onboardingDone) {
      return const [OnboardingConsentRoute()];
    }

    final resumeId = settings.resumeArticleId;
    final resumeAt = settings.resumeAt;
    if (resumeId != null &&
        resumeAt != null &&
        DateTime.now().difference(resumeAt) <= _resumeWindow) {
      final article = _articles.byId(resumeId);
      if (article != null &&
          article.display == ArticleDisplay.reader &&
          article.paragraphs.isNotEmpty) {
        return [
          const MainRoute(),
          ReaderRoute(articleId: resumeId, via: OpenMethod.autoResume.wire),
        ];
      }
    }

    return const [MainRoute()];
  }
}
