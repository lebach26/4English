import 'package:auto_route/auto_route.dart';
import 'package:domain/domain.dart';
import 'package:injectable/injectable.dart';

import '../../app.dart';

/// Nối mã màn của Gaplai ([AppRouteInfo]) với route do auto_route sinh.
///
/// Kiểu chuyển màn khai báo ở [AppRouter] theo bảng "Chuyển màn và quay lại"
/// của Hệ thống thiết kế 0.3.1.
@LazySingleton(as: BaseRouteInfoMapper)
class AppRouteInfoMapper extends BaseRouteInfoMapper {
  @override
  PageRouteInfo map(AppRouteInfo appRouteInfo) {
    return appRouteInfo.when(
      main: () => const MainRoute(),
      onboardingConsent: () => const OnboardingConsentRoute(),
      onboardingShare: () => const OnboardingShareRoute(),
      articleOpening: (url, articleId, domain, via) => ArticleOpeningRoute(
        url: url,
        articleId: articleId,
        domain: domain,
        via: via,
      ),
      reader: (articleId, via, anchorSentence) => ReaderRoute(
        articleId: articleId,
        via: via,
        anchorSentence: anchorSentence,
      ),
      readerOriginal: (articleId) => ReaderOriginalRoute(articleId: articleId),
      review: (source) => ReviewRoute(source: source),
      reviewDone: () => const ReviewDoneRoute(),
      entryDetail: (itemId) => EntryDetailRoute(itemId: itemId),
      settings: () => const SettingsRoute(),
      readerDisplay: () => const ReaderDisplayRoute(),
      quickOpen: () => const QuickOpenRoute(),
      privacy: () => const PrivacyRoute(),
      about: () => const AboutRoute(),
      policy: () => const PolicyRoute(),
      shareExtension: () => const ShareExtensionRoute(),
      quickLookup: () => QuickLookupRoute(),
    );
  }
}
