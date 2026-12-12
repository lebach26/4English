import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:domain/domain.dart';
import 'package:injectable/injectable.dart';

import 'content_extractor.dart';

/// Một trang đã tải về.
class FetchedPage {
  const FetchedPage({
    required this.statusCode,
    required this.bytes,
    required this.finalUri,
    this.contentType,
    this.redirects = const [],
  });

  final int statusCode;
  final List<int> bytes;
  final Uri finalUri;

  /// Giá trị header `Content-Type`, nếu có.
  final String? contentType;

  /// Các link đã đi qua khi chuyển hướng, theo thứ tự (để chẩn đoán).
  final List<Uri> redirects;
}

/// Tải trang qua HTTP — tách riêng để kiểm thử không cần mạng.
abstract class PageFetcher {
  /// Ném [PageTooLargeException] khi trang vượt [maxBytes]; ném
  /// [SocketException], [TimeoutException], [HttpException] khi không tải được.
  Future<FetchedPage> get(Uri uri, {required int maxBytes});
}

class PageTooLargeException implements Exception {
  const PageTooLargeException();
}

/// Tải bằng `dart:io` [HttpClient]: theo chuyển hướng, có giới hạn thời gian
/// và kích thước, không gửi cookie hay dữ liệu nào của người dùng.
@LazySingleton(as: PageFetcher)
class HttpPageFetcher implements PageFetcher {
  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration totalTimeout = Duration(seconds: 20);

  /// Trang chặn ứng dụng lạ thường vẫn mở cho trình duyệt di động.
  static const String userAgent =
      'Mozilla/5.0 (Linux; Android 14; Mobile) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/124.0 Mobile Safari/537.36';

  @override
  Future<FetchedPage> get(Uri uri, {required int maxBytes}) async {
    final client = HttpClient()
      ..connectionTimeout = connectTimeout
      ..userAgent = userAgent;
    try {
      return await _get(client, uri, maxBytes).timeout(totalTimeout);
    } finally {
      client.close(force: true);
    }
  }

  Future<FetchedPage> _get(HttpClient client, Uri uri, int maxBytes) async {
    final request = await client.getUrl(uri);
    request
      ..followRedirects = true
      ..maxRedirects = 5
      ..headers.set(
        HttpHeaders.acceptHeader,
        'text/html,application/xhtml+xml;q=0.9,*/*;q=0.5',
      )
      ..headers.set(HttpHeaders.acceptLanguageHeader, 'en,vi;q=0.8');
    final response = await request.close();

    final contentType = response.headers.value(HttpHeaders.contentTypeHeader);
    // Không phải trang web (PDF, video…): chỉ cần header để báo chưa hỗ trợ,
    // kể cả khi tệp rất lớn. Không tải phần thân — `close(force: true)` ở
    // [get] cắt kết nối.
    if (!_isHtmlLike(contentType)) {
      return FetchedPage(
        statusCode: response.statusCode,
        bytes: const [],
        finalUri: _finalUri(uri, response),
        redirects: _redirectChain(uri, response),
        contentType: contentType,
      );
    }

    if (response.contentLength > maxBytes) {
      throw const PageTooLargeException();
    }

    final bytes = BytesBuilder(copy: false);
    await for (final chunk in response) {
      bytes.add(chunk);
      if (bytes.length > maxBytes) {
        throw const PageTooLargeException();
      }
    }

    return FetchedPage(
      statusCode: response.statusCode,
      bytes: bytes.takeBytes(),
      finalUri: _finalUri(uri, response),
      redirects: _redirectChain(uri, response),
      contentType: contentType,
    );
  }

  static List<Uri> _redirectChain(Uri uri, HttpClientResponse response) {
    final chain = <Uri>[];
    var current = uri;
    for (final r in response.redirects) {
      current = current.resolveUri(r.location);
      chain.add(current);
    }

    return chain;
  }

  static Uri _finalUri(Uri uri, HttpClientResponse response) {
    var current = uri;
    for (final r in response.redirects) {
      current = current.resolveUri(r.location);
    }

    return current;
  }

  static bool _isHtmlLike(String? contentType) {
    if (contentType == null || contentType.isEmpty) {
      return true;
    }
    final type = contentType.toLowerCase();

    return type.contains('html') || type.startsWith('text/');
  }
}

/// Tải trang và tách nội dung chính — requirements YC-1.5–1.7, YC-1.10.
///
/// Nội dung bài chỉ đi từ máy chủ của bài về máy; không gửi đi đâu khác.
@LazySingleton(as: ArticleContentRepository)
class ArticleContentRepositoryImpl implements ArticleContentRepository {
  ArticleContentRepositoryImpl(this._fetcher);

  final PageFetcher _fetcher;

  /// Trang lớn hơn mức này coi như không tách được (mở trang gốc).
  static const int maxBytes = 5 * 1024 * 1024;

  @override
  Future<ContentFetchResult> fetch(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return const ContentNotReadable();
    }

    final FetchedPage page;
    try {
      page = await _fetcher.get(uri, maxBytes: maxBytes);
    } on PageTooLargeException {
      return const ContentNotReadable(NotReadableReason.tooLarge);
    } on HandshakeException {
      // Chứng chỉ lỗi, hoặc mạng đang can thiệp vào kết nối: trang gốc
      // (WebView) dùng kho chứng chỉ của hệ điều hành và tự báo lỗi.
      return const ContentNotReadable(NotReadableReason.insecure);
    } on TlsException {
      return const ContentNotReadable(NotReadableReason.insecure);
    } on SocketException catch (e) {
      // Không phân biệt được "mất mạng" với "trang không phản hồi" ở đây —
      // chỗ gọi hỏi trạng thái mạng của máy rồi mới quyết định.
      return ContentLoadFailed(isTimeout: _isTimeout(e.message));
    } on TimeoutException {
      return const ContentLoadFailed(isTimeout: true);
    } on HttpException {
      // Đóng kết nối giữa chừng, chuyển hướng vòng…
      return const ContentLoadFailed();
    }

    final kind = unsupportedKind(page.contentType);
    if (kind != null) {
      return ContentUnsupported(kind);
    }

    final status = page.statusCode;
    final html = decodeBody(page.bytes, page.contentType);
    // Cần đăng nhập, bị chặn, không tồn tại: trang gốc hiện đúng điều trang
    // muốn nói với người dùng (YC-1.6). Không cố vượt qua thử thách chống bot.
    if (status == 401 || status == 403 || isChallengePage(html)) {
      return ContentNotReadable(NotReadableReason.accessDenied, status);
    }
    if (status == 429) {
      return ContentNotReadable(NotReadableReason.rateLimited, status);
    }
    if (status < 200 || status >= 300) {
      return ContentNotReadable(NotReadableReason.httpError, status);
    }

    return _extract(html, page.finalUri);
  }

  @override
  Future<ContentFetchResult> extractFromHtml(String html, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return const ContentNotReadable();
    }
    if (html.length > maxBytes) {
      return const ContentNotReadable(NotReadableReason.tooLarge);
    }
    if (isChallengePage(html)) {
      return const ContentNotReadable(NotReadableReason.accessDenied);
    }

    return _extract(html, uri);
  }

  /// Tách nội dung trong isolate riêng để không làm giật giao diện với trang
  /// lớn (NFR hiệu năng).
  static Future<ContentFetchResult> _extract(String html, Uri base) async {
    final outcome = await Isolate.run(
      () => const ContentExtractor().analyze(html, base),
    );
    final extracted = outcome.article;

    return extracted == null
        ? ContentNotReadable(outcome.reason ?? NotReadableReason.noArticle)
        : ContentExtracted(extracted);
  }

  static bool _isTimeout(String message) =>
      message.toLowerCase().contains('timed out');

  /// Trang thử thách chống bot hoặc trang chặn truy cập trả mã 200 (một số
  /// CDN làm vậy). Chỉ nhận ra để không coi là bài; không vượt qua.
  static bool isChallengePage(String html) {
    final head = html.length > 20000 ? html.substring(0, 20000) : html;
    final title = RegExp(
      r'<title[^>]*>\s*([^<]*)',
      caseSensitive: false,
    ).firstMatch(head)?.group(1)?.trim().toLowerCase();
    const titles = {
      'just a moment...',
      'just a moment…',
      'attention required! | cloudflare',
      'access denied',
      'are you a robot?',
      'checking your browser',
      'human verification',
      'security check',
    };

    if ((title != null && titles.contains(title)) ||
        head.contains('cf-chl-') ||
        head.contains('/cdn-cgi/challenge-platform/') ||
        head.contains('_Incapsula_Resource') ||
        head.contains('captcha-delivery.com')) {
      return true;
    }
    // Trang kiểm tra trình duyệt của các CDN khác (đã gặp thật ở vov.vn, trả
    // mã 200 rồi 403): trang nhỏ, gần như không có đoạn văn, chỉ có lời nhắn
    // chờ kiểm tra. Chỉ xét trang nhỏ để không nhầm với bài nói về chủ đề này.
    // Trang chỉ có script đặt cookie rồi tải lại (đã gặp ở laodong.vn): cổng
    // kiểm tra bằng JavaScript. Trình duyệt (WebView ở trang gốc) tự qua.
    if (html.length < 3000 &&
        html.contains('document.cookie') &&
        RegExp(r'location\.(reload|replace|href)').hasMatch(html) &&
        !RegExp('<p[ >]', caseSensitive: false).hasMatch(html)) {
      return true;
    }
    if (html.length > 60000 ||
        RegExp('<p[ >]', caseSensitive: false).allMatches(html).length > 3) {
      return false;
    }

    return RegExp(
      r'verif(y|ying) (the )?(security of )?(your |the )?(connection|browser)|'
      r'checking (if the site connection is secure|your browser)|'
      r'enable (javascript|cookies) (and cookies )?to continue|'
      r'ddos protection by|browser environment',
      caseSensitive: false,
    ).hasMatch(html);
  }

  /// Loại nội dung không phải trang web (YC-1.7), điền vào
  /// `linkErrorUnsupported`; `null` khi là trang web.
  static String? unsupportedKind(String? contentType) {
    final type = (contentType ?? '').toLowerCase().split(';').first.trim();
    if (type.isEmpty || type.contains('html') || type.startsWith('text/')) {
      return null;
    }
    if (type == 'application/pdf') {
      return 'PDF';
    }
    if (type == 'application/epub+zip') {
      return 'EPUB';
    }
    if (type.startsWith('video/') || type.contains('mpegurl')) {
      return 'video';
    }
    if (type.startsWith('audio/')) {
      return 'âm thanh';
    }
    if (type.startsWith('image/')) {
      return 'ảnh';
    }

    return null;
  }

  /// Giải mã theo `charset` của header, rồi của thẻ `<meta>`; mặc định UTF-8.
  static String decodeBody(List<int> bytes, String? contentType) {
    final charset = _charsetOf(contentType) ?? _metaCharset(bytes);
    final encoding = charset == null ? null : Encoding.getByName(charset);
    if (encoding != null && encoding != utf8) {
      try {
        return encoding.decode(bytes);
      } catch (_) {
        // Rơi xuống UTF-8.
      }
    }

    return utf8.decode(bytes, allowMalformed: true);
  }

  static String? _charsetOf(String? contentType) {
    final match = RegExp(r'charset="?([\w-]+)', caseSensitive: false)
        .firstMatch(contentType ?? '');

    return match?.group(1)?.toLowerCase();
  }

  static String? _metaCharset(List<int> bytes) {
    final head = latin1.decode(
      bytes.length > 2048 ? bytes.sublist(0, 2048) : bytes,
      allowInvalid: true,
    );
    final match =
        RegExp(r'''<meta[^>]+charset=["']?([\w-]+)''', caseSensitive: false)
            .firstMatch(head);

    return match?.group(1)?.toLowerCase();
  }
}
