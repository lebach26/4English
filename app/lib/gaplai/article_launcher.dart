import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:resources/resources.dart';

import 'app_feedback.dart';

/// Yêu cầu gửi tới màn vỏ ba tab ([MainPage]) từ màn khác.
///
/// Ví dụ: "Mở bài mới" ở khối Xong bài đóng màn đọc rồi mở tấm Mở bài; "Xem
/// Lịch sử" ở menu thẻ Đọc tiếp đổi sang tab Lịch sử.
class MainActions {
  MainActions._();

  static final MainActions instance = MainActions._();

  final _openLinkSheet = StreamController<void>.broadcast();
  final _selectTab = StreamController<int>.broadcast();

  Stream<void> get openLinkSheetRequests => _openLinkSheet.stream;
  Stream<int> get selectTabRequests => _selectTab.stream;

  void requestOpenLinkSheet() => _openLinkSheet.add(null);

  void requestTab(int index) => _selectTab.add(index);

  static const int tabToday = 0;
  static const int tabVocab = 1;
  static const int tabHistory = 2;
}

/// Kết quả khi mở một link do người dùng đưa vào.
sealed class LaunchResult {
  const LaunchResult();
}

class Launched extends LaunchResult {
  const Launched();
}

class LaunchInvalid extends LaunchResult {
  const LaunchInvalid();
}

class LaunchUnsupported extends LaunchResult {
  const LaunchUnsupported(this.kind);

  final String kind;
}

class LaunchOffline extends LaunchResult {
  const LaunchOffline();
}

/// Mở bài theo bảng chuyển màn (Hệ thống thiết kế 0.3.1):
///
/// - Bài đã có phần chữ lưu tạm → thẳng RD-01, đúng vị trí đọc (YC-10.4, 10.6).
/// - Bài chỉ mở được ở trang gốc, hoặc phần chữ lưu tạm đã bị bỏ → EN-01
///   tải lại (YC-10.6); mất mạng thì báo `articleReopenOffline`.
/// - Link mới → EN-01: tách được nội dung thì RD-01 (YC-1.5), không thì RD-02
///   (YC-1.6).
class ArticleLauncher {
  ArticleLauncher({
    AppNavigator? navigator,
    ArticleRepository? articles,
    SettingsRepository? settings,
    ConnectivityRepository? connectivity,
  })  : _navigator = navigator ?? GetIt.instance.get<AppNavigator>(),
        _articles = articles ?? GetIt.instance.get<ArticleRepository>(),
        _settings = settings ?? GetIt.instance.get<SettingsRepository>(),
        _connectivity =
            connectivity ?? GetIt.instance.get<ConnectivityRepository>();

  final AppNavigator _navigator;
  final ArticleRepository _articles;
  final SettingsRepository _settings;
  final ConnectivityRepository _connectivity;
  final LinkParser _parser = const LinkParser();

  /// Mở một bài đã có trong lịch sử. [via]: chỗ người dùng chạm, để gửi
  /// `article_opened` (events.json); `null` khi chỗ đó không có trong đặc tả.
  Future<void> openArticle(
    Article article, {
    OpenMethod? via,
    String? anchorSentence,
  }) async {
    if (article.display == ArticleDisplay.reader && article.hasContent) {
      await _navigator.push(
        AppRouteInfo.reader(
          articleId: article.id,
          via: via?.wire,
          anchorSentence: anchorSentence,
        ),
      );

      return;
    }

    // Phần chữ lưu tạm đã bị bỏ (YC-1.10) hoặc bài chỉ có trang gốc: cần tải
    // lại từ link. Mất mạng thì báo rõ thay vì mở một trang sẽ lỗi (YC-10.6).
    if (!await _isOnline()) {
      AppFeedback.instance.showToast(S.current.articleReopenOffline);

      return;
    }

    await _navigator.push(AppRouteInfo.articleOpening(
      url: article.url,
      articleId: article.id,
      domain: article.domain,
      via: via?.wire,
    ));
  }

  Future<void> openById(String articleId, {OpenMethod? via}) async {
    final article = _articles.byId(articleId);
    if (article != null) {
      await openArticle(article, via: via);
    }
  }

  /// Mở link người dùng dán hoặc chia sẻ (YC-1.2, 1.3, 1.7, 10.4).
  ///
  /// [beforeNavigate] chạy ngay trước khi chuyển màn — tấm trượt dùng để tự
  /// đóng trước, nếu không thì lệnh đóng sẽ đóng nhầm màn vừa mở.
  Future<LaunchResult> openLink(
    String input, {
    VoidCallback? beforeNavigate,
  }) async {
    final parsed = _parser.parse(input);
    switch (parsed) {
      case InvalidLink():
        return const LaunchInvalid();
      case UnsupportedLink(:final kind):
        return LaunchUnsupported(kind);
      case ValidLink():
        final known = _articles.byId(parsed.id);
        if (known != null && known.paragraphs.isNotEmpty) {
          await _markOwnArticleOpened();
          beforeNavigate?.call();
          unawaited(openArticle(known, via: OpenMethod.pasteLink));

          return const Launched();
        }
        if (!await _isOnline()) {
          return const LaunchOffline();
        }
        await _markOwnArticleOpened();
        beforeNavigate?.call();
        unawaited(_navigator.push(AppRouteInfo.articleOpening(
          url: parsed.url,
          articleId: parsed.id,
          domain: parsed.domain,
          via: OpenMethod.pasteLink.wire,
        )));

        return const Launched();
    }
  }

  /// Mở một link bất kỳ (nguồn của câu gốc): bài có trong lịch sử thì mở lại,
  /// không thì mở trang. [via]: `vocab_entry` từ Chi tiết mục từ; mặt sau thẻ
  /// Gặp lại không có trong đặc tả nên không gửi sự kiện.
  Future<void> openSourceUrl(
    String? articleId,
    String url, {
    OpenMethod? via,
    String? anchorSentence,
  }) async {
    final known = articleId == null ? null : _articles.byId(articleId);
    if (known != null) {
      return openArticle(known, via: via, anchorSentence: anchorSentence);
    }
    final parsed = _parser.parse(url);
    if (parsed is ValidLink) {
      final byUrl = _articles.byId(parsed.id);
      if (byUrl != null) {
        return openArticle(byUrl, via: via, anchorSentence: anchorSentence);
      }
      await _navigator.push(AppRouteInfo.articleOpening(
        url: parsed.url,
        articleId: parsed.id,
        domain: parsed.domain,
        via: via?.wire,
      ));
    }
  }

  Future<bool> _isOnline() async {
    try {
      return await _connectivity.isOnline();
    } catch (_) {
      // Không hỏi được trạng thái mạng: cứ mở, trang tự báo lỗi nếu cần.
      return true;
    }
  }

  /// Nút nổi thu chữ sau lần đầu người dùng tự mở bài (#61).
  Future<void> _markOwnArticleOpened() async {
    if (!_settings.current.hasOpenedOwnArticle) {
      await _settings.update((s) => s.copyWith(hasOpenedOwnArticle: true));
    }
  }

  @visibleForTesting
  LinkParser get parser => _parser;
}
