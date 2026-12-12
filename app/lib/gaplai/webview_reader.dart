import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';

import 'original_page.dart';

/// Chế độ đọc từ trang đang hiển thị trong WebView — như chế độ đọc của
/// Safari, Firefox.
///
/// Dùng khi bộ tải của ứng dụng không lấy được bài (trang chặn ứng dụng tự
/// động, cổng cookie bằng JavaScript, trang dựng bằng JavaScript): WebView là
/// trình duyệt người dùng tự mở, chạy JavaScript của trang; thử thách nào cần
/// người dùng thì chính người dùng làm ở trang gốc. Lớp này chỉ ĐỌC HTML trang
/// đang hiện và đưa qua cùng bộ tách — không tự động hóa thử thách, không tải
/// gì thêm, không gửi nội dung đi đâu (YC-1.10).
class WebViewReader {
  WebViewReader({ArticleContentRepository? content})
      : _content = content ?? GetIt.instance.get<ArticleContentRepository>();

  final ArticleContentRepository _content;

  /// Tách nội dung từ trang đang hiển thị.
  Future<ContentFetchResult> extract(OriginalPageSession session) async {
    final html = await session.html();
    if (html == null || html.trim().isEmpty) {
      return const ContentNotReadable();
    }

    return _content.extractFromHtml(html, await session.currentUrl());
  }

  /// Như [extract]; nếu trang còn là trang thử thách thì chờ trang tự tải lại
  /// (trình duyệt đã qua cổng cookie bằng JavaScript) tối đa [wait], rồi thử
  /// lại một lần.
  Future<ContentFetchResult> extractAfterChallenge(
    OriginalPageSession session, {
    Duration wait = const Duration(seconds: 6),
  }) async {
    final first = await extract(session);
    if (first is! ContentNotReadable ||
        first.reason != NotReadableReason.accessDenied) {
      return first;
    }
    final loads = session.pageLoads.value;
    final reloaded = await _nextLoad(session.pageLoads, loads, wait);
    if (!reloaded) {
      return first;
    }

    return extract(session);
  }

  static Future<bool> _nextLoad(
    ValueListenable<int> loads,
    int current,
    Duration wait,
  ) {
    final done = Completer<bool>();
    void listener() {
      if (loads.value != current && !done.isCompleted) {
        done.complete(true);
      }
    }

    loads.addListener(listener);
    final timer = Timer(wait, () {
      if (!done.isCompleted) {
        done.complete(false);
      }
    });

    return done.future.whenComplete(() {
      timer.cancel();
      loads.removeListener(listener);
    });
  }
}
