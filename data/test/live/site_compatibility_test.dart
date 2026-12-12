// Bộ thử tương thích trên trang THẬT — không chạy trong lần `flutter test`
// thường (phụ thuộc mạng). Chạy:
//
//   GAPLAI_LIVE=1 flutter test test/live/site_compatibility_test.dart
//
// Tùy chọn:
//   GAPLAI_LIVE_SITES=vnexpress,bbc   chỉ thử các trang này
//   GAPLAI_LIVE_PER_SITE=3            số bài mỗi trang (mặc định 3)
//   GAPLAI_LIVE_OUT=build/live        thư mục ghi báo cáo JSON + Markdown
//
// Với mỗi bài: chẩn đoán từng tầng (DNS → TCP → TLS → HTTP) để tách lỗi mạng
// khỏi lỗi ứng dụng, rồi chạy ĐÚNG đường tải + tách của ứng dụng
// (`HttpPageFetcher` + `ArticleContentRepositoryImpl`) và chấm chất lượng.
//
// Lịch sự với trang: tuần tự, nghỉ giữa các yêu cầu, giới hạn thời gian. Không
// vượt thử thách chống bot, tường phí hay bộ lọc mạng; chỉ ghi nhận.
@Timeout(Duration(minutes: 30))
library;

import 'dart:convert';
import 'dart:io';

import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'site_matrix.dart';

final bool _enabled = Platform.environment['GAPLAI_LIVE'] == '1';

void main() {
  test(
    'tương thích trang thật',
    () async {
      final only = (Platform.environment['GAPLAI_LIVE_SITES'] ?? '')
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toSet();
      final perSite =
          int.tryParse(Platform.environment['GAPLAI_LIVE_PER_SITE'] ?? '') ?? 3;
      final outDir = Directory(
        Platform.environment['GAPLAI_LIVE_OUT'] ?? 'build/live_report',
      )..createSync(recursive: true);

      final results = <Map<String, Object?>>[];
      for (final site in siteMatrix) {
        if (only.isNotEmpty && !only.contains(site.id)) {
          continue;
        }
        final urls = [...site.articles];
        if (urls.length < perSite) {
          final discovered = await discoverArticles(site, perSite);
          results.add(discovered.report);
          urls.addAll(
            discovered.urls.where((u) => !urls.contains(u)).take(
                  perSite - urls.length,
                ),
          );
        }
        // Không tìm được bài nào (trang chủ bị chặn, lỗi mạng): vẫn thử trang
        // chủ để có bằng chứng phân loại.
        if (urls.isEmpty && site.indexPages.isNotEmpty) {
          final r = await probeArticle(site, site.indexPages.first);
          r['kind'] = 'article';
          r['note'] = 'index_only: không tìm được link bài';
          results.add(r);
          // ignore: avoid_print
          print(summaryLine(r));
        }
        for (final url in urls.take(perSite)) {
          final r = await probeArticle(site, url);
          results.add(r);
          // ignore: avoid_print
          print(summaryLine(r));
          await Future<void>.delayed(const Duration(milliseconds: 600));
        }
      }

      final stamp = DateTime.now().toUtc().toIso8601String();
      final env = {
        'timestamp': stamp,
        'os': Platform.operatingSystem,
        'dart': Platform.version.split(' ').first,
        'proxy_env': Platform.environment.keys
            .where((k) => k.toLowerCase().contains('proxy'))
            .toList(),
      };
      File('${outDir.path}/live_report.json').writeAsStringSync(
        const JsonEncoder.withIndent('  ')
            .convert({'environment': env, 'results': results}),
      );
      File('${outDir.path}/live_report.md')
          .writeAsStringSync(markdownReport(env, results));
      // ignore: avoid_print
      print('REPORT ${outDir.absolute.path}/live_report.md');
    },
    skip: _enabled ? null : 'Đặt GAPLAI_LIVE=1 để thử trên trang thật.',
  );
}

// --------------------------------------------------------------- tìm bài

/// Lấy link bài từ trang chủ / trang chuyên mục theo mẫu link của trang.
Future<({List<String> urls, Map<String, Object?> report})> discoverArticles(
  SiteCase site,
  int count,
) async {
  final found = <String>[];
  final notes = <String>[];
  for (final index in site.indexPages) {
    try {
      final page = await HttpPageFetcher().get(Uri.parse(index),
          maxBytes: ArticleContentRepositoryImpl.maxBytes);
      final html = ArticleContentRepositoryImpl.decodeBody(
        page.bytes,
        page.contentType,
      );
      final base = page.finalUri;
      for (final m in RegExp(r'''href=["']([^"'#]+)["']''').allMatches(html)) {
        final href = base.resolve(m.group(1)!.trim()).toString();
        if (site.articlePattern.hasMatch(href) && !found.contains(href)) {
          found.add(href);
        }
      }
      notes.add('$index → ${page.statusCode}, ${found.length} link bài');
    } catch (e) {
      notes.add('$index → ${e.runtimeType}: ${_short('$e')}');
    }
    if (found.length >= count * 4) {
      break;
    }
    await Future<void>.delayed(const Duration(milliseconds: 400));
  }

  // Trải đều theo chuyên mục (đoạn đầu của đường dẫn) cho đa dạng.
  final bySection = <String, List<String>>{};
  for (final u in found) {
    final seg = Uri.parse(u).pathSegments;
    bySection.putIfAbsent(seg.length > 1 ? seg.first : '', () => []).add(u);
  }
  final picked = <String>[];
  while (picked.length < count && bySection.values.any((l) => l.isNotEmpty)) {
    for (final list in bySection.values) {
      if (list.isNotEmpty && picked.length < count) {
        picked.add(list.removeAt(0));
      }
    }
  }

  return (
    urls: picked,
    report: {
      'site': site.id,
      'kind': 'discovery',
      'notes': notes,
      'found': found.length,
    },
  );
}

// -------------------------------------------------------------- chẩn đoán

Future<Map<String, Object?>> probeArticle(SiteCase site, String url) async {
  final uri = Uri.parse(url);
  final r = <String, Object?>{
    'site': site.id,
    'group': site.group,
    'kind': 'article',
    'url': url,
    'tested_at': DateTime.now().toUtc().toIso8601String(),
  };

  // 1. DNS
  final sw = Stopwatch()..start();
  List<InternetAddress> addresses;
  try {
    addresses = await InternetAddress.lookup(uri.host)
        .timeout(const Duration(seconds: 8));
    r['dns'] = {
      'ok': true,
      'ms': sw.elapsedMilliseconds,
      'addresses': addresses.take(3).map((a) => a.address).toList(),
    };
  } catch (e) {
    r['dns'] = {'ok': false, 'error': _short('$e')};
    r['category'] = 'dns';

    return r;
  }

  // 2. TCP (thử lần lượt từng địa chỉ, như trình duyệt)
  sw.reset();
  String? tcpError;
  InternetAddress? reached;
  for (final a in addresses.take(3)) {
    try {
      final s = await Socket.connect(
        a,
        443,
        timeout: const Duration(seconds: 8),
      );
      s.destroy();
      reached = a;
      break;
    } catch (e) {
      tcpError = _short('$e');
    }
  }
  r['tcp'] = reached != null
      ? {'ok': true, 'ms': sw.elapsedMilliseconds, 'address': reached.address}
      : {'ok': false, 'error': tcpError};

  // 3. TLS — ghi bên cấp chứng chỉ để nhận ra proxy giải mã TLS.
  if (reached != null) {
    sw.reset();
    String? badIssuer;
    try {
      final s = await SecureSocket.connect(
        uri.host,
        443,
        timeout: const Duration(seconds: 8),
        onBadCertificate: (cert) {
          badIssuer = cert.issuer;

          return false;
        },
      );
      final issuer = s.peerCertificate?.issuer;
      s.destroy();
      r['tls'] = {'ok': true, 'ms': sw.elapsedMilliseconds, 'issuer': issuer};
    } catch (e) {
      r['tls'] = {
        'ok': false,
        'error': _short('$e'),
        if (badIssuer != null) 'issuer': badIssuer,
      };
    }
  }

  // 4. HTTP qua đúng bộ tải của ứng dụng.
  sw.reset();
  FetchedPage? page;
  try {
    page = await HttpPageFetcher()
        .get(uri, maxBytes: ArticleContentRepositoryImpl.maxBytes);
    r['http'] = {
      'ok': true,
      'ms': sw.elapsedMilliseconds,
      'status': page.statusCode,
      'final_url': page.finalUri.toString(),
      'redirects': page.redirects.map((u) => u.toString()).toList(),
      'content_type': page.contentType,
      'bytes': page.bytes.length,
    };
  } catch (e) {
    r['http'] = {
      'ok': false,
      'ms': sw.elapsedMilliseconds,
      'error': '${e.runtimeType}: ${_short('$e')}',
    };
  }

  // 5. Đường tải + tách của ứng dụng (dùng lại trang vừa tải).
  final fetched = page;
  if (fetched == null) {
    r['category'] = _networkCategory(r);
    r['app_result'] = 'load_failed → EN-01 hỏi mạng: còn mạng thì trang gốc';

    return r;
  }
  final html = ArticleContentRepositoryImpl.decodeBody(
    fetched.bytes,
    fetched.contentType,
  );
  r['page_signals'] = pageSignals(html);
  final result =
      await ArticleContentRepositoryImpl(_OnePage(fetched)).fetch(url);
  switch (result) {
    case ContentExtracted(:final article):
      r['app_result'] = 'reader';
      r['quality'] = assessQuality(article, html, site);
      r['category'] = (r['quality']! as Map)['pass'] == true
          ? 'ok'
          : 'extracted_low_quality';
    case ContentNotReadable(:final reason, :final statusCode):
      r['app_result'] = 'original(${reason.name})';
      r['category'] = switch (reason) {
        NotReadableReason.accessDenied =>
          _isNetworkFilter(html) ? 'corporate_filter' : 'http_403_or_challenge',
        NotReadableReason.rateLimited => 'http_429',
        NotReadableReason.httpError => 'http_$statusCode',
        NotReadableReason.indexPage => 'index_page',
        NotReadableReason.tooLong => 'too_long',
        NotReadableReason.tooLarge => 'too_large',
        NotReadableReason.insecure => 'tls',
        NotReadableReason.unreachable => 'unreachable',
        NotReadableReason.noArticle =>
          (r['page_signals']! as Map)['js_rendered'] == true
              ? 'js_required'
              : (r['page_signals']! as Map)['media_page'] == true
                  ? 'media_page'
                  : 'extraction_failed',
      };
    case ContentUnsupported(:final kind):
      r['app_result'] = 'unsupported($kind)';
      r['category'] = 'unsupported_type';
    case ContentLoadFailed():
      r['app_result'] = 'load_failed';
      r['category'] = 'load_failed';
  }

  return r;
}

String _networkCategory(Map<String, Object?> r) {
  final tcp = r['tcp'] as Map?;
  final tls = r['tls'] as Map?;
  final http = r['http'] as Map?;
  if (tcp?['ok'] == false) {
    return '${tcp?['error']}'.contains('timed out') ? 'tcp_timeout' : 'tcp';
  }
  if (tls?['ok'] == false) {
    return 'tls';
  }
  final error = '${http?['error']}';
  if (error.contains('timed out') || error.contains('Timeout')) {
    return 'http_timeout';
  }

  return 'http_transport';
}

bool _isNetworkFilter(String html) => RegExp(
        'URL Filtering|Notification: Policy|vi phạm quy định sử dụng Internet',
        caseSensitive: false)
    .hasMatch(html);

/// Dấu hiệu kỹ thuật của trang — để biết trang có cần JavaScript không.
Map<String, Object?> pageSignals(String html) {
  final textOnly = html
      .replaceAll(RegExp(r'<script[\s\S]*?</script>', caseSensitive: false), '')
      .replaceAll(RegExp(r'<style[\s\S]*?</style>', caseSensitive: false), '')
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ');
  final pCount = RegExp('<p[ >]', caseSensitive: false).allMatches(html).length;
  final hasLdBody = html.contains('"articleBody"');
  final appShell = RegExp(
    r'''<div id=["'](root|app|__next|__nuxt)["'][^>]*>\s*</div>''',
  ).hasMatch(html);

  return {
    'html_bytes': html.length,
    'visible_text_chars': textOnly.length,
    'p_tags': pCount,
    'json_ld': html.contains('application/ld+json'),
    'json_ld_article_body': hasLdBody,
    'next_data': html.contains('__NEXT_DATA__'),
    'nuxt': html.contains('__NUXT__'),
    'og_title': html.contains('og:title'),
    'amp_link': html.contains('rel="amphtml"'),
    // Trang video/âm thanh: có trình phát, gần như không có đoạn văn.
    'media_page': pCount < 20 &&
        RegExp('<video|<audio|og:type" content="video|No media source',
                caseSensitive: false)
            .hasMatch(html),
    // Ít đoạn văn trong HTML ban đầu nhưng là khung ứng dụng JS.
    'js_rendered': (appShell || pCount < 3) && textOnly.length < 3000,
  };
}

// -------------------------------------------------------------- chất lượng

/// Ngưỡng chất lượng — một bài "đạt" khi qua hết.
Map<String, Object?> assessQuality(
  ExtractedArticle a,
  String html,
  SiteCase site,
) {
  final paragraphs = a.paragraphs;
  final chars = paragraphs.fold<int>(0, (s, p) => s + p.length);
  final unique = paragraphs.toSet().length;
  final dupRatio = paragraphs.isEmpty ? 0.0 : 1 - unique / paragraphs.length;
  final all = paragraphs.join('\n');
  final junk = [
    for (final w in site.group == 'vi' ? junkVi : junkEn)
      // Chỉ tính dòng NGẮN bắt đầu bằng từ đó — đoạn văn thật có thể mở đầu
      // bằng "Chia sẻ…".
      if (RegExp('(^|\\n)$w[^\\n]{0,25}(\\n|\$)', caseSensitive: false)
          .hasMatch(all))
        w,
  ];
  final mojibake = RegExp('Ã.|Æ°|á»|Ä‘').hasMatch(all);
  final hasDiacritics = RegExp(
          '[àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ]')
      .hasMatch(all.toLowerCase());
  final ogTitle = RegExp(
    r'''<meta[^>]+property=["']og:title["'][^>]+content=["']([^"']+)''',
  ).firstMatch(html)?.group(1);
  // Ô bảng ngắn là bình thường; chỉ xét các khối chữ ngoài bảng.
  final flowing = [
    for (final b in a.blocks)
      if (b.isText && b.kind != ContentBlockKind.heading)
        paragraphs[b.paragraph],
  ];
  final shortParagraphs =
      flowing.where((p) => p.length < 25).length / (flowing.length + 1);

  final checks = <String, bool>{
    'title': a.title.trim().length >= 8,
    'length': chars >= 600,
    'paragraphs': paragraphs.length >= 3,
    'no_duplicates': dupRatio <= 0.1,
    'no_junk_lines': junk.isEmpty,
    'encoding': !mojibake && (site.group != 'vi' || hasDiacritics),
    'not_fragmented': shortParagraphs < 0.4,
  };

  return {
    'pass': checks.values.every((v) => v),
    'checks': checks,
    'title': a.title,
    'og_title': ogTitle,
    'chars': chars,
    'paragraphs': paragraphs.length,
    'blocks': {
      for (final k in ContentBlockKind.values)
        if (a.blocks.any((b) => b.kind == k))
          k.name: a.blocks.where((b) => b.kind == k).length,
    },
    'duplicate_ratio': double.parse(dupRatio.toStringAsFixed(2)),
    'junk_found': junk,
    'first': paragraphs.take(2).map(_short).toList(),
    'last': paragraphs.reversed.take(2).map(_short).toList(),
  };
}

/// Dòng thường là rác nếu còn sót trong bài.
const junkVi = [
  'Quảng cáo',
  'Xem thêm',
  'Đọc thêm',
  'Tin liên quan',
  'Bình luận',
  'Chia sẻ',
  'Theo dõi',
  'Tags?:',
  'Từ khóa',
];
const junkEn = [
  'Advertisement',
  'Read more',
  'Related',
  'Share this',
  'Sign up',
  'Cookie',
  'Subscribe',
];

// --------------------------------------------------------------- báo cáo

String summaryLine(Map<String, Object?> r) {
  final http = r['http'] as Map?;
  final q = r['quality'] as Map?;

  return 'LIVE ${r['site']} ${r['category']} '
      'http=${http?['status'] ?? http?['error']} app=${r['app_result']} '
      '${q == null ? '' : 'chars=${q['chars']} paras=${q['paragraphs']} '
          'fails=${(q['checks'] as Map).entries.where((e) => e.value == false).map((e) => e.key).toList()}'} '
      '${r['url']}';
}

String markdownReport(
  Map<String, Object?> env,
  List<Map<String, Object?>> results,
) {
  final b = StringBuffer()
    ..writeln('# Thử tương thích trang thật')
    ..writeln()
    ..writeln('- Thời điểm: ${env['timestamp']}')
    ..writeln('- Môi trường: ${env['os']}, Dart ${env['dart']}')
    ..writeln()
    ..writeln('| Trang | Bài | DNS/TCP/TLS | HTTP | Cần JS | Ứng dụng | '
        'Chất lượng | Phân loại |')
    ..writeln('|---|---|---|---|---|---|---|---|');
  for (final r in results.where((r) => r['kind'] == 'article')) {
    String ok(Object? m) => m == null
        ? '–'
        : (m as Map)['ok'] == true
            ? '✓'
            : '✗';
    final http = r['http'] as Map?;
    final q = r['quality'] as Map?;
    final signals = r['page_signals'] as Map?;
    final failed = q == null
        ? ''
        : (q['checks'] as Map)
            .entries
            .where((e) => e.value == false)
            .map((e) => e.key)
            .join(', ');
    b.writeln('| ${r['site']} | ${r['url']} | '
        '${ok(r['dns'])}/${ok(r['tcp'])}/${ok(r['tls'])} | '
        '${http?['status'] ?? _short('${http?['error']}', 40)} | '
        '${signals?['js_rendered'] == true ? 'có thể' : 'không'} | '
        '${r['app_result']} | '
        '${q == null ? '–' : '${q['chars']} ký tự, ${q['paragraphs']} đoạn'
            '${failed.isEmpty ? ', đạt' : ', trượt: $failed'}'} | '
        '${r['category']} |');
  }
  b
    ..writeln()
    ..writeln('## Tìm link bài')
    ..writeln();
  for (final r in results.where((r) => r['kind'] == 'discovery')) {
    b.writeln('- ${r['site']}: ${(r['notes'] as List).join('; ')}');
  }

  return b.toString();
}

String _short(String s, [int max = 120]) {
  final one = s.replaceAll(RegExp(r'\s+'), ' ').trim();

  return one.length > max ? '${one.substring(0, max)}…' : one;
}

/// Trả lại trang đã tải — để chạy đường của ứng dụng mà không tải lần hai.
class _OnePage implements PageFetcher {
  _OnePage(this.page);

  final FetchedPage page;

  @override
  Future<FetchedPage> get(Uri uri, {required int maxBytes}) async => page;
}
