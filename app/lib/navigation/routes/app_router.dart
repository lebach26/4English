import 'package:app/app.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

/// Bảng chuyển màn của Gaplai.
///
/// Kiểu chuyển lấy từ Hệ thống thiết kế 0.3.1, mục "Chuyển màn và quay lại":
///
/// | Màn | Kiểu chuyển |
/// |---|---|
/// | OB-01, OB-02, VB-02, ST-01…ST-04 | Đẩy: trượt 24 px và mờ, vào 280 ms decelerate, ra 220 ms |
/// | EN-01, RD-01, RD-02, RV-01 | Nhô lên 16 px và mờ (vào chế độ tập trung) |
/// | RV-02, SX-01, LK-02 | Thay, mờ dần |
/// | HM-01, VB-01, HS-01 | Mờ dần (đổi tab trong [MainRoute], không đẩy màn) |
///
/// Lớp phủ (tấm trượt, hộp thoại, menu ⋯) KHÔNG có route riêng: mở ngay tại
/// màn gọi để Back chỉ đóng lớp phủ, không rời màn.
///
/// Lưu ý khi sửa file này: AutoRouterGenerator đọc trực tiếp danh sách dưới
/// đây, nên mỗi route phải là một lời gọi `CustomRoute(...)`/`AutoRoute(...)`
/// viết thẳng ra. Gói vào hàm phụ trợ thì generator không thấy và route sẽ
/// không được sinh.
@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class AppRouter extends $AppRouter {
  @override
  RouteType get defaultRouteType => const RouteType.material();

  @override
  final List<AutoRoute> routes = [
    mainScreenRouter,
    // Bắt đầu và mở bài.
    CustomRoute(
      page: OnboardingConsentRoute.page,
      path: '/onboarding',
      transitionsBuilder: pushTransition,
      durationInMilliseconds: 280,
      reverseDurationInMilliseconds: 220,
    ),
    CustomRoute(
      page: OnboardingShareRoute.page,
      path: '/onboarding/share',
      transitionsBuilder: pushTransition,
      durationInMilliseconds: 280,
      reverseDurationInMilliseconds: 220,
    ),
    CustomRoute(
      page: ArticleOpeningRoute.page,
      path: '/opening',
      transitionsBuilder: focusTransition,
      durationInMilliseconds: 280,
      reverseDurationInMilliseconds: 200,
    ),
    // Đọc, tra, dịch.
    CustomRoute(
      page: ReaderRoute.page,
      path: '/reader',
      transitionsBuilder: focusTransition,
      durationInMilliseconds: 280,
      reverseDurationInMilliseconds: 200,
    ),
    CustomRoute(
      page: ReaderOriginalRoute.page,
      path: '/reader/original',
      transitionsBuilder: focusTransition,
      durationInMilliseconds: 280,
      reverseDurationInMilliseconds: 200,
    ),
    // Gặp lại.
    CustomRoute(
      page: ReviewRoute.page,
      path: '/review',
      transitionsBuilder: focusTransition,
      durationInMilliseconds: 280,
      reverseDurationInMilliseconds: 200,
    ),
    CustomRoute(
      page: ReviewDoneRoute.page,
      path: '/review/done',
      transitionsBuilder: TransitionsBuilders.fadeIn,
      durationInMilliseconds: 200,
    ),
    // Sổ từ.
    CustomRoute(
      page: EntryDetailRoute.page,
      path: '/entry',
      transitionsBuilder: pushTransition,
      durationInMilliseconds: 280,
      reverseDurationInMilliseconds: 220,
    ),
    // Cài đặt và dữ liệu.
    CustomRoute(
      page: SettingsRoute.page,
      path: '/settings',
      transitionsBuilder: pushTransition,
      durationInMilliseconds: 280,
      reverseDurationInMilliseconds: 220,
    ),
    CustomRoute(
      page: ReaderDisplayRoute.page,
      path: '/settings/display',
      transitionsBuilder: pushTransition,
      durationInMilliseconds: 280,
      reverseDurationInMilliseconds: 220,
    ),
    CustomRoute(
      page: QuickOpenRoute.page,
      path: '/settings/quick-open',
      transitionsBuilder: pushTransition,
      durationInMilliseconds: 280,
      reverseDurationInMilliseconds: 220,
    ),
    CustomRoute(
      page: PrivacyRoute.page,
      path: '/settings/privacy',
      transitionsBuilder: pushTransition,
      durationInMilliseconds: 280,
      reverseDurationInMilliseconds: 220,
    ),
    CustomRoute(
      page: AboutRoute.page,
      path: '/settings/about',
      transitionsBuilder: pushTransition,
      durationInMilliseconds: 280,
      reverseDurationInMilliseconds: 220,
    ),
    CustomRoute(
      page: PolicyRoute.page,
      path: '/settings/policy',
      transitionsBuilder: pushTransition,
      durationInMilliseconds: 280,
      reverseDurationInMilliseconds: 220,
    ),
    // Ngoài ứng dụng.
    CustomRoute(
      page: ShareExtensionRoute.page,
      path: '/share-extension',
      transitionsBuilder: TransitionsBuilders.fadeIn,
      durationInMilliseconds: 200,
    ),
    CustomRoute(
      page: QuickLookupRoute.page,
      path: '/quick-lookup',
      transitionsBuilder: TransitionsBuilders.fadeIn,
      durationInMilliseconds: 200,
    ),
  ];
}

var mainScreenRouter = CustomRoute(
  transitionsBuilder: TransitionsBuilders.fadeIn,
  durationInMilliseconds: 200,
  page: MainRoute.page,
  path: '/main',
);

/// Đẩy màn: trượt 24 px theo trục ngang và mờ.
RouteTransitionsBuilder get pushTransition => slideAndFade(const Offset(24, 0));

/// Vào chế độ tập trung: nhô lên 16 px và mờ, tách khỏi không gian tab.
RouteTransitionsBuilder get focusTransition => slideAndFade(const Offset(0, 16));

/// Trượt một khoảng CỐ ĐỊNH (px) kèm mờ dần.
///
/// `TransitionsBuilders` sẵn có trượt cả chiều rộng màn, trong khi thiết kế nói
/// rõ 24 px khi đẩy màn và 16 px khi vào chế độ tập trung.
/// Giảm chuyển động: chỉ còn mờ dần.
RouteTransitionsBuilder slideAndFade(Offset begin) {
  return (context, animation, secondaryAnimation, child) {
    if (context.reduceMotion) {
      return FadeTransition(opacity: animation, child: child);
    }

    final curved = CurvedAnimation(
      parent: animation,
      curve: AppMotion.decelerate,
      reverseCurve: AppMotion.accelerate,
    );

    return FadeTransition(
      opacity: curved,
      child: AnimatedBuilder(
        animation: curved,
        builder: (context, _) => Transform.translate(
          offset: begin * (1 - curved.value),
          child: child,
        ),
      ),
    );
  };
}

@RoutePage()
class EmptyPage extends AutoRouter {
  const EmptyPage({super.key});
}
