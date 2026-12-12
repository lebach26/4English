import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Sự kiện từ trang gốc gửi qua kênh JavaScript.
sealed class OriginalPageMessage {
  const OriginalPageMessage();
}

/// Người dùng chọn chữ trong trang (YC-1.6: tra bằng cách chọn chữ).
class SelectionMessage extends OriginalPageMessage {
  const SelectionMessage({required this.text, required this.context});

  final String text;

  /// Chữ của khối chứa vùng chọn — để lấy câu gốc khi lưu.
  final String context;
}

/// Vị trí cuộn của trang: [position] = mép trên, [reached] = mép dưới (0–1).
class ScrollMessage extends OriginalPageMessage {
  const ScrollMessage({required this.position, required this.reached});

  final double position;
  final double reached;
}

/// Một phiên trang gốc: WebView được tạo ở EN-01 và dùng lại ở RD-02, để trang
/// không phải tải lại hai lần.
class OriginalPageSession {
  OriginalPageSession._(this.url) : isAttached = true {
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(_channel, onMessageReceived: _onMessage)
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) async {
          await controller.runJavaScript(_bridgeScript);
          if (!loaded.isCompleted) {
            loaded.complete();
          }
          // Mỗi lần trang tải xong (kể cả khi trang tự tải lại sau thử thách
          // mà trình duyệt hoặc người dùng đã vượt qua).
          pageLoads.value++;
        },
        onWebResourceError: (error) {
          // Chỉ lỗi của chính trang (không phải ảnh, quảng cáo) mới là lỗi mở.
          if ((error.isForMainFrame ?? true) && !loaded.isCompleted) {
            errorType = error.errorType;
            failed.value = true;
          }
        },
      ))
      ..loadRequest(Uri.parse(url));
  }

  /// Phiên không gắn WebView — chỉ cho kiểm thử (môi trường test không có
  /// WebView). Test tự gọi `loaded.complete()` hoặc đặt [failed].
  @visibleForTesting
  OriginalPageSession.detached(this.url, {this.debugHtml}) : isAttached = false;

  /// Có WebView thật (luôn đúng ngoài kiểm thử).
  final bool isAttached;

  /// HTML trả về thay cho WebView — chỉ cho kiểm thử.
  @visibleForTesting
  String? debugHtml;

  /// Số lần trang tải xong trong WebView.
  final ValueNotifier<int> pageLoads = ValueNotifier(0);

  /// HTML của trang ĐANG HIỂN THỊ (sau khi JavaScript của trang đã chạy) —
  /// cho chế độ đọc từ trang gốc. Chỉ đọc từ WebView của người dùng, không
  /// tải gì thêm. `null` khi không lấy được.
  Future<String?> html() async {
    if (!isAttached) {
      return debugHtml;
    }
    try {
      final raw = await controller.runJavaScriptReturningResult(
        'document.documentElement.outerHTML',
      );

      return decodeJsString(raw);
    } catch (_) {
      return null;
    }
  }

  /// Link trang đang hiển thị (có thể khác link ban đầu sau chuyển hướng).
  Future<String> currentUrl() async {
    if (!isAttached) {
      return url;
    }
    try {
      return await controller.currentUrl() ?? url;
    } catch (_) {
      return url;
    }
  }

  /// Android trả chuỗi JavaScript dưới dạng chuỗi JSON (có ngoặc kép, ký tự
  /// thoát); iOS trả chuỗi trần.
  @visibleForTesting
  static String? decodeJsString(Object? raw) {
    if (raw is! String) {
      return null;
    }
    if (raw.length >= 2 && raw.startsWith('"') && raw.endsWith('"')) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is String) {
          return decoded;
        }
      } on FormatException {
        // Không phải chuỗi JSON: dùng nguyên văn.
      }
    }

    return raw;
  }

  static final Map<String, OriginalPageSession> _sessions = {};

  /// Phiên của bài [articleId]; tạo mới và bắt đầu tải nếu chưa có.
  static OriginalPageSession obtain(String articleId, String url) =>
      _sessions.putIfAbsent(articleId, () => OriginalPageSession._(url));

  /// Đặt sẵn phiên cho bài [articleId] — chỉ cho kiểm thử.
  @visibleForTesting
  static void debugRegister(String articleId, OriginalPageSession session) =>
      _sessions[articleId] = session;

  /// Bỏ phiên khi rời trang gốc, để giải phóng WebView.
  static void release(String articleId) => _sessions.remove(articleId);

  static const String _channel = 'GaplaiBridge';

  final String url;
  late final WebViewController controller;

  /// Trang đã tải xong lần đầu.
  final Completer<void> loaded = Completer<void>();

  /// Tải trang lỗi (mất mạng, trang không tồn tại).
  final ValueNotifier<bool> failed = ValueNotifier(false);

  /// Loại lỗi WebView báo cho lần tải lỗi gần nhất, nếu nền tảng cho biết.
  WebResourceErrorType? errorType;

  /// Lỗi chứng chỉ, bắt tay TLS: kết nối không an toàn (không phải mất mạng).
  bool get isInsecure => errorType == WebResourceErrorType.failedSslHandshake;

  final _messages = StreamController<OriginalPageMessage>.broadcast();
  Stream<OriginalPageMessage> get messages => _messages.stream;

  Future<void> retry() {
    failed.value = false;
    errorType = null;
    if (!isAttached) {
      return Future.value();
    }

    return controller.loadRequest(Uri.parse(url));
  }

  Future<String?> title() async {
    try {
      return await controller.getTitle();
    } catch (_) {
      return null;
    }
  }

  /// Cuộn tới vị trí đã đọc (YC-1.8). [position] trong 0–1.
  Future<void> scrollTo(double position) async {
    if (!isAttached) {
      return;
    }
    await controller.runJavaScript(
      'window.scrollTo(0, ${position.clamp(0.0, 1.0)} * '
      'Math.max(0, document.documentElement.scrollHeight - window.innerHeight));',
    );
  }

  void _onMessage(JavaScriptMessage message) {
    try {
      final data = jsonDecode(message.message);
      if (data is! Map) {
        return;
      }
      switch (data['type']) {
        case 'sel':
          _messages.add(SelectionMessage(
            text: (data['text'] as String? ?? '').trim(),
            context: (data['ctx'] as String? ?? '').trim(),
          ));
        case 'scroll':
          _messages.add(ScrollMessage(
            position: (data['pos'] as num? ?? 0).toDouble(),
            reached: (data['reach'] as num? ?? 0).toDouble(),
          ));
      }
    } on FormatException {
      // Bỏ qua tin nhắn không đúng định dạng từ trang.
    }
  }

  /// Gắn một lần mỗi trang: báo vùng chọn chữ và vị trí cuộn. Không gửi gì ra
  /// khỏi máy — chỉ nói chuyện với ứng dụng qua kênh nội bộ (YC-6.7).
  static const String _bridgeScript = '''
(function () {
  if (window.__gaplaiBridge) { return; }
  window.__gaplaiBridge = true;
  var selTimer = null;
  document.addEventListener('selectionchange', function () {
    clearTimeout(selTimer);
    selTimer = setTimeout(function () {
      var s = window.getSelection();
      var text = s ? s.toString() : '';
      var ctx = '';
      if (s && s.anchorNode) {
        var node = s.anchorNode.nodeType === 1 ? s.anchorNode : s.anchorNode.parentElement;
        ctx = node && node.innerText ? node.innerText : '';
      }
      $_channel.postMessage(JSON.stringify({type: 'sel', text: text, ctx: ctx.slice(0, 3000)}));
    }, 250);
  });
  var scrollTimer = null;
  window.addEventListener('scroll', function () {
    clearTimeout(scrollTimer);
    scrollTimer = setTimeout(function () {
      var h = document.documentElement;
      var max = Math.max(1, h.scrollHeight - window.innerHeight);
      $_channel.postMessage(JSON.stringify({
        type: 'scroll',
        pos: window.scrollY / max,
        reach: (window.scrollY + window.innerHeight) / Math.max(1, h.scrollHeight)
      }));
    }, 300);
  }, {passive: true});
})();
''';

  /// Câu trong [context] chứa [selection] — câu gốc khi lưu từ trang gốc.
  static String sentenceFor(String selection, String context) {
    if (context.isEmpty) {
      return selection;
    }
    final sentences = context
        .split(RegExp(r'(?<=[.!?])\s+|\n+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty);
    for (final sentence in sentences) {
      if (sentence.contains(selection)) {
        return sentence;
      }
    }

    return selection;
  }
}
