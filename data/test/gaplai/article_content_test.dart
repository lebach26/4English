import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

// Trang báo dựng tay cho kiểm thử: đủ các phần phải bỏ (menu, thanh bên, bình
// luận, quảng cáo, nút chia sẻ, chân trang) và các khối của YC-1.5a.
const _newsPage = '''
<!doctype html>
<html><head>
<meta charset="utf-8">
<title>Cities rethink the office | Daily Example</title>
<meta property="og:title" content="Cities rethink the office">
<meta property="og:site_name" content="Daily Example">
<link rel="canonical" href="https://news.example/2026/office?ref=home">
<script>var tracking = "do not read";</script>
<style>.x{color:red}</style>
</head><body>
<header class="site-header"><a href="/">Home</a> <a href="/world">World</a></header>
<nav><ul><li><a href="/a">Politics</a></li><li><a href="/b">Business</a></li></ul></nav>
<div class="ad-banner">Buy one get one free today only</div>
<main>
<article class="article-body">
  <h1>Cities rethink the office</h1>
  <div class="share-tools"><a href="#">Share on social</a></div>
  <p>Five years after offices emptied, city planners are negotiating with
     landlords about what to do with <a href="/topics/towers">empty towers</a>,
     and many prefer housing over more desks.</p>
  <figure>
    <img data-src="/img/tower.jpg" src="data:image/gif;base64,R0lGOD"
         srcset="/img/tower-480.jpg 480w, /img/tower-1200.jpg 1200w"
         width="1200" height="800" alt="A tower">
    <figcaption>An empty tower in the city centre.</figcaption>
  </figure>
  <h2>What changed</h2>
  <p>Employees now negotiate their working hours with managers, and most
     prefer a flexible schedule that keeps two office days a week.</p>
  <ol>
    <li>Convert floors to flats.</li>
    <li>Share space between firms.
      <ul><li>Smaller teams book by the hour.</li></ul>
    </li>
  </ol>
  <blockquote><p>The question is no longer whether people can work from home,
     but how teams decide when to meet.</p></blockquote>
  <pre><code>if (office.isEmpty) {
  convert();
}</code></pre>
  <table>
    <tr><th>City</th><th>Empty floors</th></tr>
    <tr><td>Lisbon</td><td>Twelve percent</td></tr>
  </table>
  <iframe src="https://www.youtube.com/embed/abc"></iframe>
  <p>Last spring, the council rolled out a policy that let developers pick
     their own timelines. Builders were reluctant at first, but the first
     projects opened this autumn and filled within weeks.</p>
  <img src="/pixel.gif" width="1" height="1">
</article>
<aside class="sidebar"><p>Most read: ten things you missed this week.</p></aside>
<section id="comments" class="comments"><p>Great article, thanks for writing!</p></section>
</main>
<footer><p>Copyright Daily Example. All rights reserved.</p></footer>
</body></html>
''';

const _loginPage = '''
<html><head><title>Sign in</title></head><body>
<form><p>Please sign in to continue reading this story.</p>
<input name="email"><button>Sign in</button></form>
</body></html>
''';

// Trang thử thách của Cloudflare — rút gọn từ trang thật apnews.com trả về
// (16/10/2026, HTTP 403, tiêu đề "Just a moment...").
const _cloudflareChallenge = '''
<!DOCTYPE html><html lang="en-US"><head><title>Just a moment...</title>
<meta http-equiv="refresh" content="390"></head><body>
<div class="main-wrapper"><div class="main-content">
<h1 class="zone-name-title h1">apnews.com</h1>
<p>Verifying you are human. This may take a few seconds.</p></div></div>
<script src="/cdn-cgi/challenge-platform/h/b/orchestrate/chl_page/v1"></script>
</body></html>
''';

// Trang chặn của bộ lọc URL mạng nơi làm việc — rút gọn từ trang thật nhận
// được khi mở skysports.com (16/10/2026, HTTP 403). Đã bỏ thông tin cá nhân.
const _networkFilterPage = '''
<!DOCTYPE HTML PUBLIC "-//W3C//DTD HTML 4.01 Transitional//EN">
<html><head><title>Notification: Policy: URL Filtering</title></head><body>
<p>CẢNH BÁO</p>
<p>Trang web anh/chị vừa truy cập vi phạm quy định sử dụng Internet.
Trang web này có nội dung thuộc loại: Sports and Recreation</p>
</body></html>
''';

// Cấu trúc bài BBC News (bbc.com/news/articles/…, 16/10/2026): các khối nằm
// trong `data-component`, không có class gợi ý. Chữ đã thay bằng câu trung
// tính; chỉ giữ cấu trúc.
const _bbcStylePage = '''
<!DOCTYPE html><html lang="en-GB"><head>
<title>Banks expect tax changes in the Budget - BBC News</title>
<meta property="og:title" content="Banks expect tax changes in the Budget">
<meta property="og:type" content="article">
<script type="application/ld+json">{"@context":"http://schema.org",
"@type":"NewsArticle","headline":"Banks expect tax changes in the Budget"}</script>
</head><body><div id="__next"><main><article>
<div data-component="headline-block"><h1>Banks expect tax changes in the Budget</h1></div>
<div data-component="byline-block"><div><time datetime="2026-10-15T17:14:36Z">7 hours ago</time></div>
<div><span>Jane Doe</span><span>Business editor</span></div></div>
<div data-component="image-block"><figure><img src="/img/bank.jpg" width="976" height="549" alt="">
<figcaption>A bank branch in the city</figcaption></figure></div>
<div data-component="text-block"><p>Senior banking executives say they expect the sector to be part of the coming tax changes, according to people familiar with the plans.</p></div>
<div data-component="text-block"><p>The finance ministry is looking for ways to raise money without raising the main rates of income tax, national insurance or value added tax.</p></div>
<div data-component="ad-slot"><div>Advertisement</div></div>
<div data-component="text-block"><p>Banks already pay a surcharge on their profits, and executives argue that a further rise would make the country less attractive for investment.</p></div>
<div data-component="text-block"><p>Officials declined to comment on what they called speculation ahead of the announcement, which is due at the end of next month.</p></div>
<div data-component="links-block"><h2>Related</h2><ul><li><a href="/news/a">Interest rates held</a></li><li><a href="/news/b">What the Budget means for you</a></li></ul></div>
<div data-component="tag-list-block"><ul><li><a href="/topics/tax">Tax</a></li><li><a href="/topics/banking">UK banking</a></li></ul></div>
</article></main></div></body></html>
''';

class _FakeFetcher implements PageFetcher {
  _FakeFetcher(this.handler);

  final FutureOr<FetchedPage> Function(Uri uri) handler;
  int calls = 0;

  @override
  Future<FetchedPage> get(Uri uri, {required int maxBytes}) async {
    calls++;

    return handler(uri);
  }
}

FetchedPage _page(
  String body, {
  int status = 200,
  String? type = 'text/html; charset=utf-8',
  String url = 'https://news.example/2026/office',
}) =>
    FetchedPage(
      statusCode: status,
      bytes: utf8.encode(body),
      finalUri: Uri.parse(url),
      contentType: type,
    );

void main() {
  final base = Uri.parse('https://news.example/2026/office');
  const extractor = ContentExtractor();

  group('ContentExtractor (YC-1.5, YC-1.5a)', () {
    late ExtractedArticle a;

    setUp(() {
      a = extractor.extract(_newsPage, base)!;
    });

    String textOf(ContentBlock b) => a.paragraphs[b.paragraph];

    test('đọc tiêu đề, tên nguồn và link chuẩn của trang', () {
      expect(a.title, 'Cities rethink the office');
      expect(a.siteName, 'Daily Example');
      expect(a.canonicalUrl, 'https://news.example/2026/office?ref=home');
    });

    test('bỏ menu, quảng cáo, chia sẻ, thanh bên, bình luận, chân trang', () {
      final all = a.paragraphs.join(' ');
      for (final junk in [
        'Politics',
        'Buy one',
        'Share on social',
        'Most read',
        'Great article',
        'Copyright',
        'tracking',
      ]) {
        expect(all, isNot(contains(junk)), reason: junk);
      }
    });

    test('không lặp lại tiêu đề bài trong thân bài', () {
      expect(
        a.blocks.where(
          (b) => b.isText && textOf(b) == 'Cities rethink the office',
        ),
        isEmpty,
      );
    });

    test('dựng đủ các khối theo thứ tự trong bài', () {
      expect(a.blocks.map((b) => b.kind).toList(), [
        ContentBlockKind.paragraph,
        ContentBlockKind.image,
        ContentBlockKind.heading,
        ContentBlockKind.paragraph,
        ContentBlockKind.listItem,
        ContentBlockKind.listItem,
        ContentBlockKind.listItem,
        ContentBlockKind.quote,
        ContentBlockKind.code,
        ContentBlockKind.table,
        ContentBlockKind.embed,
        ContentBlockKind.paragraph,
      ]);
    });

    test('chữ được gom khoảng trắng, mục danh sách có số và độ sâu', () {
      expect(
        textOf(a.blocks.first),
        startsWith('Five years after offices emptied, city planners are '
            'negotiating with landlords'),
      );
      final items =
          a.blocks.where((b) => b.kind == ContentBlockKind.listItem).toList();
      expect(textOf(items[0]), 'Convert floors to flats.');
      expect(items[0].ordinal, 1);
      expect(textOf(items[1]), 'Share space between firms.');
      expect(items[1].ordinal, 2);
      expect(textOf(items[2]), 'Smaller teams book by the hour.');
      expect(items[2].level, 1);
      expect(items[2].ordinal, isNull);
    });

    test('ảnh: link tuyệt đối từ ảnh tải trễ, kèm chú thích và tỉ lệ', () {
      final img = a.blocks.firstWhere((b) => b.kind == ContentBlockKind.image);
      expect(img.src, 'https://news.example/img/tower.jpg');
      expect(img.caption, 'An empty tower in the city centre.');
      expect(img.aspectRatio, closeTo(1.5, 0.001));
      // Ảnh đếm lượt xem 1×1 bị bỏ.
      expect(
        a.blocks.where((b) => b.kind == ContentBlockKind.image),
        hasLength(1),
      );
    });

    test('khối mã giữ nguyên xuống dòng và không vào phần chữ tra được', () {
      final code = a.blocks.firstWhere((b) => b.kind == ContentBlockKind.code);
      expect(code.code, contains('{\n  convert();\n}'));
      expect(a.paragraphs.join(' '), isNot(contains('convert()')));
    });

    test('bảng: mỗi ô là một đơn vị chữ tra được', () {
      final table =
          a.blocks.firstWhere((b) => b.kind == ContentBlockKind.table);
      expect(
        table.rows.map((r) => r.map((i) => a.paragraphs[i]).toList()).toList(),
        [
          ['City', 'Empty floors'],
          ['Lisbon', 'Twelve percent'],
        ],
      );
    });

    test('video nhúng thành dòng ghi chú', () {
      final embed =
          a.blocks.firstWhere((b) => b.kind == ContentBlockKind.embed);
      expect(embed.embedKind, EmbedKind.video);
    });

    test('liên kết giữ đúng khoảng chữ và link tuyệt đối', () {
      final link = a.links.single;
      final text = a.paragraphs[link.paragraph];
      expect(text.substring(link.start, link.end), 'empty towers');
      expect(link.href, 'https://news.example/topics/towers');
    });

    test('trang cần đăng nhập hoặc quá ngắn: không tách (YC-1.6)', () {
      expect(extractor.extract(_loginPage, base), isNull);
      expect(
        extractor.extract('<html><body><p>Hi.</p></body></html>', base),
        isNull,
      );
    });

    test(
        'mục lồng nhau kiểu Wikipedia: lấy cả bài, bỏ chú thích, tham khảo, '
        'nút sửa, danh sách toàn link, tiêu đề phụ trống', () {
      const sentence = 'Remote work changed how teams plan their week, and '
          'many managers now measure output rather than hours. ';
      const html = '''
<html><body><main><div class="mw-parser-output">
<section><p>Remote work<sup class="reference"><a href="#n1">[a]</a></sup> is the practice of working from home. $sentence</p></section>
<section><h2>History<span class="mw-editsection"><a href="/edit">edit</a></span></h2>
  <p>$sentence $sentence</p>
  <section><h3>Early years</h3><p>$sentence $sentence</p></section>
  <section><h3>Recent years</h3><p>$sentence $sentence</p></section>
</section>
<section><h2>Effects</h2><p>$sentence $sentence</p></section>
<section><h2>See also</h2><ul>
  <li><a href="/wiki/Telecommuting">Telecommuting</a></li>
  <li><a href="/wiki/Gig_economy">Gig economy</a></li>
</ul></section>
<section><h2>References</h2><div class="reflist"><ol class="references">
  <li>Smith, J. (2020). A study of remote work. Journal of Work.</li>
</ol></div></section>
</div></main></body></html>
''';

      final a = extractor.extract(html, base)!;
      final all = a.paragraphs.join(' | ');

      expect(a.paragraphs.first, startsWith('Remote work is the practice'));
      expect(all, contains('Early years'));
      expect(all, contains('Recent years'));
      expect(all, contains('Effects'));
      for (final junk in ['[a]', 'edit', 'Telecommuting', 'Smith, J.']) {
        expect(all, isNot(contains(junk)), reason: junk);
      }
      // "See also", "References" không còn nội dung theo sau: bỏ.
      expect(all, isNot(contains('See also')));
      expect(all, isNot(contains('References')));
      // Chỉ số chữ được đánh lại liền nhau, theo thứ tự khối.
      final indices = [
        for (final b in a.blocks)
          if (b.isText) b.paragraph
      ];
      expect(indices, List.generate(a.paragraphs.length, (i) => i));
    });

    test('trang cỡ sách (quá giới hạn chữ): mở ở trang gốc (NFR-13)', () {
      final paragraph =
          '<p>${'A long sentence of a very long book. ' * 20}</p>';
      const pages = (ContentExtractor.maxTextLength ~/ 700) + 10;
      final html = '<html><body><article>${paragraph * pages}</article>'
          '</body></html>';

      expect(extractor.extract(html, base), isNull);
    });

    test(
        'kiểu BBC (data-component): bỏ giờ đăng, tác giả, quảng cáo, liên '
        'quan, thẻ chủ đề', () {
      final a = extractor.extract(
        _bbcStylePage,
        Uri.parse('https://www.bbc.com/news/articles/c32l4k2xdvrzo'),
      )!;
      final all = a.paragraphs.join(' | ');

      expect(a.title, 'Banks expect tax changes in the Budget');
      expect(a.paragraphs.first, startsWith('Senior banking executives'));
      expect(a.paragraphs.last, startsWith('Officials declined'));
      expect(a.paragraphs, hasLength(4));
      for (final junk in [
        '7 hours ago',
        'Jane Doe',
        'Advertisement',
        'Related',
        'Interest rates',
        'UK banking',
      ]) {
        expect(all, isNot(contains(junk)), reason: junk);
      }
      final image =
          a.blocks.firstWhere((b) => b.kind == ContentBlockKind.image);
      expect(image.src, 'https://www.bbc.com/img/bank.jpg');
      expect(image.caption, 'A bank branch in the city');
    });

    test(
        'trang chủ, trang danh sách: không phải bài (đã gặp thật ở '
        'aljazeera.com)', () {
      const teaser = '<div class="article-card"><h3>Young artists bridge two '
          'cities</h3><p>Experts say the new programme connects students who '
          'have never met, and teachers hope it will continue next year.</p>'
          '</div>';
      final home = '<html><head><meta property="og:type" content="website">'
          '</head><body><main>${teaser * 8}</main></body></html>';

      final atRoot =
          extractor.analyze(home, Uri.parse('https://news.example/'));
      expect(atRoot.article, isNull);
      expect(atRoot.reason, NotReadableReason.indexPage);

      const collection = '<script type="application/ld+json">'
          '{"@type":"CollectionPage","name":"World"}</script>';
      final section = extractor.analyze(
        '<html><head>$collection</head><body><main>${teaser * 8}</main>'
        '</body></html>',
        Uri.parse('https://news.example/world'),
      );
      expect(section.reason, NotReadableReason.indexPage);
    });

    test('JSON-LD articleBody: dùng khi DOM thiếu (trang dựng bằng JS)', () {
      const body = 'The first paragraph explains what happened in the city '
          'council meeting on Tuesday evening.\n\nThe second paragraph '
          'quotes the mayor, who said the budget would be balanced by '
          'spring.\n\nThe third paragraph describes how residents reacted, '
          'and what the opposition plans to do next week. Several local '
          'groups have already asked for a second public consultation.'
          '\n\nThe final '
          'paragraph lists the dates of the next public hearings and where '
          'to watch them online, together with a short guide for first-time '
          'visitors who want to ask questions during the session.';
      final html = '<html><head><title>Council budget</title>'
          '<script type="application/ld+json">${jsonEncode({
            '@context': 'https://schema.org',
            '@type': 'NewsArticle',
            'headline': 'Council agrees budget',
            'articleBody': body,
          })}</script></head><body><div id="root"></div>'
          '<script src="/app.js"></script></body></html>';

      final a = extractor.extract(
        html,
        Uri.parse('https://news.example/2026/council-budget'),
      )!;

      expect(a.paragraphs, hasLength(4));
      expect(a.paragraphs.first, startsWith('The first paragraph'));
      expect(a.title, 'Council budget');
    });

    test(
        'JSON-LD bài trả phí (isAccessibleForFree: false): không dùng '
        'articleBody — không vượt tường phí', () {
      final html = '<html><head><script type="application/ld+json">'
          '${jsonEncode({
            '@type': 'NewsArticle',
            'headline': 'Members only',
            'isAccessibleForFree': false,
            'articleBody': 'Paid sentence number one. ' * 60,
          })}</script></head><body><div id="root">'
          '<p>Subscribe to read this story.</p></div></body></html>';

      expect(
        extractor.analyze(html, Uri.parse('https://news.example/2026/paid')),
        (article: null, reason: NotReadableReason.noArticle),
      );
    });

    test('JSON-LD hỏng không làm sập, vẫn tách từ DOM', () {
      final html = _newsPage.replaceFirst(
        '<script>',
        '<script type="application/ld+json">{not json</script><script>',
      );

      expect(extractor.extract(html, base), isNotNull);
    });

    test('trang không dùng <p>: vẫn lấy được chữ trong khối', () {
      const sentence = 'This sentence lives in a plain div without '
          'paragraph tags, which some blogs still produce today. ';
      final html = '<html><body><div class="post-content">'
          '<div>${sentence * 4}</div><div>${sentence * 4}</div>'
          '</div></body></html>';
      final result = extractor.extract(html, base);
      expect(result, isNotNull);
      expect(result!.paragraphs, hasLength(2));
    });
  });

  // Hồi quy cho các lỗi tìm ra khi thử trang thật (16/10/2026). Mỗi mẫu dựng
  // lại ĐÚNG cấu trúc DOM đã gặp; chữ thay bằng câu trung tính.
  group('Mẫu từ trang thật (hồi quy)', () {
    final vn = Uri.parse('https://bao.example/bai-viet-123456.html');
    const vi1 = 'Thành phố đang triển khai nhiều giải pháp để giảm ùn tắc '
        'giao thông vào giờ cao điểm, đặc biệt tại các nút giao lớn. Lực '
        'lượng chức năng được tăng cường để phân luồng từ sáng sớm.';
    const vi2 = 'Theo sở Xây dựng, các công trình sẽ được hoàn thành trước '
        'cuối năm, người dân có thể theo dõi tiến độ trên cổng thông tin. '
        'Mọi góp ý được tiếp nhận qua đường dây nóng của thành phố.';
    const vi3 = 'Nhiều chuyên gia cho rằng cần kết hợp mở rộng đường với '
        'phát triển giao thông công cộng để giải quyết tận gốc vấn đề. Họ '
        'đề xuất thêm các tuyến xe buýt nhanh nối với khu vực ngoại thành.';

    String textOf(ExtractedArticle a) => a.paragraphs.join('\n');

    test(
        'thân bài trong class gợi ý quảng cáo (VnExpress `block_ads_connect`) '
        'không bị xóa', () {
      const html = '<html><body><article class="article_detail"><div '
          'class="fck_detail width_common block_ads_connect"><p '
          'class="Normal">$vi1</p><p class="Normal">$vi2</p><p '
          'class="Normal">$vi3</p><p class="Normal">$vi1 $vi2</p></div>'
          '<div class="ads_banner"><p>Quảng cáo</p></div></article>'
          '</body></html>';

      final a = extractor.extract(html, vn)!;

      expect(a.paragraphs, hasLength(4));
      expect(textOf(a), isNot(contains('Quảng cáo')));
    });

    test(
        'bài ảnh: đoạn văn nằm trong chú thích ảnh (VnExpress) thành đoạn '
        'tra được', () {
      String fig(int i, String text) => '<figure><img data-src="/a$i.jpg" '
          'width="680" height="453"><figcaption class="desc_cation"><div '
          'class="inner_caption"><p class="Normal">$text</p><p '
          'class="Normal">$vi3</p></div></figcaption></figure>';
      final html = '<html><body><article class="fck_detail_photo">'
          '${fig(1, vi1)}${fig(2, vi2)}${fig(3, vi1)}</article></body></html>';

      final a = extractor.extract(html, vn)!;

      expect(a.blocks.where((b) => b.kind == ContentBlockKind.image),
          hasLength(3));
      expect(
          a.blocks
              .where((b) => b.kind == ContentBlockKind.image)
              .every((b) => b.caption.isEmpty),
          isTrue);
      expect(a.paragraphs.first, vi1);
      expect(a.paragraphs, contains(vi2));
    });

    test('lưới thẻ bài liên quan có class phụ khác nhau (Znews) bị bỏ', () {
      String card(int i, String extra) =>
          '<article class="article-item $extra"><p class="article-thumbnail">'
          '<a href="/bai-khac-$i.html"><img src="/t$i.jpg"></a></p><header>'
          '<p class="article-title"><a href="/bai-khac-$i.html">Tiêu đề một '
          'bài khác số $i trong mục liên quan</a></p></header><p '
          'class="article-meta"><time>06:00 12/10/2026</time></p><p '
          'class="article-summary">Tóm tắt của bài khác số $i: một đoạn đủ dài, '
          'có dấu phẩy, có vài mệnh đề, để bộ chấm điểm tưởng là văn xuôi, '
          'giống cách trang thật viết phần giới thiệu.</p></article>';
      final html = '<html><body><div class="page-wrapper"><article '
          'class="the-article"><div class="the-article-body"><p>$vi1</p>'
          '<p>$vi2</p><p>$vi3</p></div></article><div class="article-list">'
          '${[
        for (var i = 0; i < 10; i++)
          card(i, i.isEven ? 'type-text' : 'type-picture short'),
      ].join()}'
          '</div></div></body></html>';

      final a = extractor.extract(html, vn)!;

      expect(a.paragraphs, [vi1, vi2, vi3]);
    });

    test(
        'đoạn văn rải mỗi ô bảng một đoạn (bài ảnh Znews): lấy đúng thân '
        'bài, không lấy cả trang', () {
      String cell(int i, String text) => '<table class="picture"><tbody><tr>'
          '<td class="pic"><img data-src="/p$i.jpg" width="2500" '
          'height="1665"></td></tr><tr><td class="pCaption caption"><p>'
          '$text</p></td></tr></tbody></table>';
      final html = '<html><body><div class="page-wrapper"><header><p>Thông '
          'tin uy tín 24h</p></header><div class="the-article-body">'
          '${cell(1, vi1)}${cell(2, vi2)}${cell(3, vi3)}${cell(4, vi1)}'
          '${cell(5, vi2)}${cell(6, vi3)}</div><div class="box-info"><p>'
          'Thành lập năm 2000, một doanh nghiệp được nhắc trong bài với nhiều '
          'dự án hạ tầng, có mã cổ phiếu niêm yết trên sàn.</p><p>Một đoạn '
          'giới thiệu doanh nghiệp khác, cũng dài, cũng có dấu phẩy, nằm '
          'ngoài thân bài.</p></div><div class="box-category">'
          '${[
        for (var i = 0; i < 25; i++)
          '<a href="/chuyen-muc-$i">Chuyên mục số $i của trang</a> ',
      ].join()}</div></div></body></html>';

      final a = extractor.extract(html, vn)!;

      expect(a.paragraphs.first, vi1);
      expect(textOf(a), isNot(contains('Thông tin uy tín')));
      expect(textOf(a), isNot(contains('Thành lập năm 2000')));
      expect(a.paragraphs, hasLength(6));
      expect(a.blocks.where((b) => b.kind == ContentBlockKind.image),
          hasLength(6));
    });

    test('đoạn sapo nằm ngoài khối thân bài vẫn được giữ', () {
      const lead = 'Sapo: dự án hạ tầng lớn nhất năm được khởi công sáng nay, '
          'với tổng vốn đầu tư gần một nghìn tỷ đồng.';
      const html = '<html><body><article class="article_detail"><p '
          'class="description">$lead</p><div class="fck_detail">'
          '<p>$vi1</p><p>$vi2</p><p>$vi3</p><p>$vi1 $vi2</p></div>'
          '</article></body></html>';

      final a = extractor.extract(html, vn)!;

      expect(a.paragraphs.first, lead);
    });

    test('dòng chỉ có ngày giờ (tiếng Việt và tiếng Anh) bị bỏ', () {
      const html = '<html><body><article><p>Thứ sáu, 16/10/2026 08:54 '
          '(GMT+7)</p><p>$vi1</p><p>06:00 12/10/2026</p><p>$vi2</p>'
          '<p>Oct 16, 2026, 8:54 AM</p><p>$vi3</p><p>Năm 2026 thành phố đặt '
          'mục tiêu giảm 20% thời gian ùn tắc tại 28 điểm nóng.</p>'
          '</article></body></html>';

      final a = extractor.extract(html, vn)!;

      expect(a.paragraphs, hasLength(4));
      expect(a.paragraphs.last, startsWith('Năm 2026'));
    });

    test(
        'thẻ link bọc khối giữa bài (Guardian "Read more") bị bỏ; link chỉ '
        'bọc ảnh vẫn là ảnh', () {
      const en = 'The council approved the plan after a long debate on '
          'Tuesday evening, and work is expected to begin next spring. '
          'Residents will be able to comment on the details until June. ';
      const html = '<html><body><article><p>$en</p><figure><a '
          'href="/other-story"><div><div>Officials reject claims about the '
          'budget</div><div>Read more</div></div></a></figure><p>$en</p>'
          '<p><a href="/big.jpg"><img src="/photo.jpg" width="800" '
          'height="600"></a></p><p>$en $en</p></article></body></html>';

      final a = extractor.extract(
        html,
        Uri.parse('https://news.example/2026/oct/15/plan'),
      )!;

      expect(textOf(a), isNot(contains('Read more')));
      expect(textOf(a), isNot(contains('Officials reject')));
      expect(a.blocks.where((b) => b.kind == ContentBlockKind.image),
          hasLength(1));
    });

    test('chữ tiếng Việt giữ nguyên dấu và dấu câu', () {
      const html = '<html><head><meta charset="utf-8"><meta '
          'property="og:title" content="Hạ thủy nhịp cầu đi bộ qua sông Sài '
          'Gòn"></head><body><article><p>$vi1</p><p>“$vi2”</p><p>$vi3 '
          '— ghi nhận lúc 2h20.</p></article></body></html>';

      final a = extractor.extract(html, vn)!;

      expect(a.title, 'Hạ thủy nhịp cầu đi bộ qua sông Sài Gòn');
      expect(a.paragraphs[1], '“$vi2”');
      expect(a.paragraphs[2], endsWith('— ghi nhận lúc 2h20.'));
    });

    test(
        'trang kiểm tra trình duyệt của CDN khác Cloudflare (VOV) là trang '
        'chặn, không phải bài', () {
      const vovChallenge = '<!DOCTYPE html><html><head><title>Embed Iframe'
          '</title><script>var _jsc_ch_conf = {};</script></head><body><div '
          'class="container"><div class="tip">Before accessing the website, '
          'it is necessary to verify the security of the connection and '
          'browser environment.</div><div class="footer-tip">Verifying '
          'browser environment, this process may take a few seconds, please '
          'wait...</div></div></body></html>';

      expect(
          ArticleContentRepositoryImpl.isChallengePage(vovChallenge), isTrue);
      // Bài thật nói về chủ đề này thì không bị nhận nhầm.
      expect(ArticleContentRepositoryImpl.isChallengePage(_newsPage), isFalse);
    });

    test('trang chỉ có video (VOA bài học video): không tách, về trang gốc',
        () {
      const html = '<html><head><meta property="og:type" content="article">'
          '</head><body><article><video src="/v.mp4"></video><p>Share</p>'
          '<p>No media source currently available</p><p>Lesson 1: Welcome!'
          '</p></article></body></html>';

      expect(
        extractor
            .analyze(
              html,
              Uri.parse('https://learning.example/a/lesson-one/1.html'),
            )
            .reason,
        NotReadableReason.noArticle,
      );
    });
  });

  group('ArticleContentRepositoryImpl', () {
    test('trang web tách được → chế độ đọc', () async {
      final repo = ArticleContentRepositoryImpl(
        _FakeFetcher((_) => _page(_newsPage)),
      );

      final result = await repo.fetch('https://news.example/2026/office');

      expect(result, isA<ContentExtracted>());
      expect(
        (result as ContentExtracted).article.title,
        'Cities rethink the office',
      );
    });

    test('PDF, video, ảnh → báo chưa hỗ trợ (YC-1.7)', () async {
      for (final (type, kind) in [
        ('application/pdf', 'PDF'),
        ('video/mp4', 'video'),
        ('image/png', 'ảnh'),
      ]) {
        final repo = ArticleContentRepositoryImpl(
          _FakeFetcher((_) => _page('', type: type)),
        );
        final result = await repo.fetch('https://news.example/file');
        expect(result, isA<ContentUnsupported>(), reason: type);
        expect((result as ContentUnsupported).kind, kind);
      }
    });

    test('trang lỗi, bị chặn, quá ngắn → trang gốc, kèm đúng lý do (YC-1.6)',
        () async {
      for (final (page, reason, status) in [
        (_page(_newsPage, status: 401), NotReadableReason.accessDenied, 401),
        (_page(_newsPage, status: 403), NotReadableReason.accessDenied, 403),
        (_page(_newsPage, status: 429), NotReadableReason.rateLimited, 429),
        (_page(_newsPage, status: 404), NotReadableReason.httpError, 404),
        (_page(_newsPage, status: 503), NotReadableReason.httpError, 503),
        // Thử thách chống bot của CDN (đã gặp thật ở apnews.com, 403).
        (
          _page(_cloudflareChallenge, status: 403),
          NotReadableReason.accessDenied,
          403
        ),
        // Một số CDN trả thử thách với mã 200.
        (_page(_cloudflareChallenge), NotReadableReason.accessDenied, 200),
        // Trang chặn của bộ lọc mạng nơi làm việc (đã gặp thật, 403).
        (
          _page(_networkFilterPage, status: 403),
          NotReadableReason.accessDenied,
          403
        ),
        (_page(_loginPage), NotReadableReason.noArticle, null),
        // Thử thách trả mã 405 (đã gặp thật ở arstechnica.com, tiêu đề
        // "Human Verification"): là bị chặn, không phải lỗi HTTP chung.
        (
          _page(
              '<html><head><title>Human Verification</title></head><body>'
              '<div id="challenge"></div></body></html>',
              status: 405),
          NotReadableReason.accessDenied,
          405
        ),
        // Cổng kiểm tra bằng cookie JavaScript (đã gặp thật ở laodong.vn,
        // mã 200, trang 177 byte).
        (
          _page('<html><body><script>document.cookie="D1N=abc; path=/";'
              'window.location.reload(true);</script></body></html>'),
          NotReadableReason.accessDenied,
          200
        ),
      ]) {
        final repo = ArticleContentRepositoryImpl(_FakeFetcher((_) => page));
        final result = await repo.fetch('https://news.example/x');
        expect(result, isA<ContentNotReadable>(), reason: '$reason');
        expect((result as ContentNotReadable).reason, reason);
        if (status != null && status != 200) {
          expect(result.statusCode, status);
        }
      }
    });

    test('lỗi kết nối, hết giờ → lỗi tải (chỗ gọi tự hỏi trạng thái mạng)',
        () async {
      Future<ContentFetchResult> fetchWith(Object error) =>
          ArticleContentRepositoryImpl(_FakeFetcher((_) => throw error))
              .fetch('https://news.example/x');

      // Đúng thông điệp Dart đã gặp thật với bbc.co.uk.
      final connectTimeout = await fetchWith(const SocketException(
        'HTTP connection timed out after 0:00:10.000000, host: '
        'www.bbc.co.uk, port: 443',
      ));
      final refused =
          await fetchWith(const SocketException('Connection refused'));
      final total = await fetchWith(TimeoutException('slow'));
      final closed = await fetchWith(const HttpException('Connection closed'));

      expect((connectTimeout as ContentLoadFailed).isTimeout, isTrue);
      expect((refused as ContentLoadFailed).isTimeout, isFalse);
      expect((total as ContentLoadFailed).isTimeout, isTrue);
      expect(closed, isA<ContentLoadFailed>());
    });

    test('chứng chỉ lỗi → trang gốc, lý do insecure', () async {
      final result = await ArticleContentRepositoryImpl(
        _FakeFetcher((_) => throw const HandshakeException('bad cert')),
      ).fetch('https://news.example/x');

      expect((result as ContentNotReadable).reason, NotReadableReason.insecure);
    });

    test('trang quá lớn → trang gốc; link không phải http(s) → không tải',
        () async {
      final fetcher = _FakeFetcher((_) => throw const PageTooLargeException());
      final repo = ArticleContentRepositoryImpl(fetcher);

      expect(
        await repo.fetch('https://news.example/huge'),
        isA<ContentNotReadable>(),
      );
      expect(
        await repo.fetch('file:///etc/passwd'),
        isA<ContentNotReadable>(),
      );
      expect(fetcher.calls, 1);
    });

    test(
        'extractFromHtml (chế độ đọc từ WebView): bài → tách được, không tải '
        'gì; trang còn thử thách → accessDenied', () async {
      final fetcher = _FakeFetcher((_) => throw StateError('không được tải'));
      final repo = ArticleContentRepositoryImpl(fetcher);

      final article = await repo.extractFromHtml(
        _newsPage,
        'https://news.example/2026/office',
      );
      final challenge = await repo.extractFromHtml(
        _cloudflareChallenge,
        'https://news.example/2026/office',
      );
      final badUrl = await repo.extractFromHtml(_newsPage, 'file:///x');

      expect(article, isA<ContentExtracted>());
      expect(
        (article as ContentExtracted).article.title,
        'Cities rethink the office',
      );
      expect(
        (challenge as ContentNotReadable).reason,
        NotReadableReason.accessDenied,
      );
      expect(badUrl, isA<ContentNotReadable>());
      expect(fetcher.calls, 0);
    });

    test('giải mã theo charset của trang', () {
      final bytes = latin1.encode('<p>café</p>');
      expect(
        ArticleContentRepositoryImpl.decodeBody(
          bytes,
          'text/html; charset=ISO-8859-1',
        ),
        '<p>café</p>',
      );
      expect(
        ArticleContentRepositoryImpl.decodeBody(
          [...latin1.encode('<meta charset="iso-8859-1">'), ...bytes],
          'text/html',
        ),
        contains('café'),
      );
      expect(
        ArticleContentRepositoryImpl.decodeBody(utf8.encode('phở'), null),
        'phở',
      );
    });
  });

  group('Lưu tạm nội dung (YC-1.9, YC-1.10, YC-10.6)', () {
    late Directory dir;
    final now = DateTime(2026, 10, 15, 9);

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('gaplai_content');
    });

    tearDown(() async {
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    });

    Future<GaplaiLocalStore> openStore() =>
        GaplaiLocalStore.openAt(File('${dir.path}/store.json'), now: now);

    Article fromExtracted(String id, DateTime at) {
      final e = const ContentExtractor().extract(_newsPage, base)!;

      return Article(
        id: id,
        url: 'https://$id',
        title: e.title,
        domain: 'news.example',
        paragraphs: e.paragraphs,
        blocks: e.blocks,
        links: e.links,
        firstOpenedAt: at,
        lastReadAt: at,
      );
    }

    test('khối và liên kết còn nguyên sau khi mở lại ứng dụng', () async {
      final repo = ArticleRepositoryImpl(await openStore());
      final saved = fromExtracted('news.example/a', now);
      await repo.saveContent(saved);

      final reopened = ArticleRepositoryImpl(await openStore());
      final article = reopened.byId('news.example/a')!;

      expect(article.paragraphs, saved.paragraphs);
      expect(
        article.blocks.map((b) => b.kind).toList(),
        saved.blocks.map((b) => b.kind).toList(),
      );
      expect(article.blocks[1].src, saved.blocks[1].src);
      final table =
          article.blocks.firstWhere((b) => b.kind == ContentBlockKind.table);
      expect(table.rows, hasLength(2));
      expect(article.links.single.href, saved.links.single.href);
    });

    test('saveContent không tăng số lần mở; tải lại giữ vị trí đọc', () async {
      final repo = ArticleRepositoryImpl(await openStore());
      final first =
          await repo.saveContent(fromExtracted('news.example/a', now));
      expect(first.openCount, 0);

      await repo.open(first);
      await repo.updateProgress(
        'news.example/a',
        position: 0.4,
        farthest: 0.5,
      );
      await repo.saveContent(
        fromExtracted('news.example/a', now.add(const Duration(days: 2))),
      );

      final article = repo.byId('news.example/a')!;
      expect(article.openCount, 1);
      expect(article.position, 0.4);
      expect(article.progress, 0.5);
    });

    test('quá 50 bài: bài cũ nhất bỏ cả phần chữ lẫn khối (YC-1.10)', () async {
      final repo = ArticleRepositoryImpl(await openStore());
      for (var i = 0; i <= GaplaiLocalStore.maxCachedArticles; i++) {
        await repo.saveContent(
          fromExtracted('news.example/$i', now.add(Duration(minutes: i))),
        );
      }

      final oldest = repo.byId('news.example/0')!;
      expect(oldest.hasContent, isFalse);
      expect(oldest.blocks, isEmpty);
      expect(oldest.links, isEmpty);
      expect(repo.byId('news.example/1')!.hasContent, isTrue);
    });

    test('phần chữ nằm ở tệp riêng; lưu tiến độ chỉ ghi tệp chính nhỏ',
        () async {
      final store = await openStore();
      final repo = ArticleRepositoryImpl(store);
      await repo.saveContent(fromExtracted('news.example/a', now));

      final contentDir =
          Directory('${dir.path}/${GaplaiLocalStore.contentDirName}');
      final files = contentDir.listSync().whereType<File>().toList();
      expect(files, hasLength(1));
      final written = files.single.lastModifiedSync();
      final main = File('${dir.path}/store.json').readAsStringSync();
      expect(main, isNot(contains('negotiating with')));

      await Future<void>.delayed(const Duration(milliseconds: 20));
      await repo.updateProgress('news.example/a', position: 0.3, farthest: 0.3);
      await store.flush();

      expect(files.single.lastModifiedSync(), written);
      final reopened = ArticleRepositoryImpl(await openStore());
      expect(reopened.byId('news.example/a')!.paragraphs.first,
          startsWith('Five years after'));
      expect(reopened.byId('news.example/a')!.position, 0.3);
    });

    test('mở lại ứng dụng nhiều lần: phần chữ vẫn còn (không bị dọn nhầm)',
        () async {
      await ArticleRepositoryImpl(await openStore())
          .saveContent(fromExtracted('news.example/a', now));

      for (var i = 0; i < 3; i++) {
        final repo = ArticleRepositoryImpl(await openStore());
        expect(repo.byId('news.example/a')!.hasContent, isTrue, reason: '$i');
      }
    });

    test('dữ liệu cũ (phần chữ trong tệp chính) được chuyển sang tệp riêng',
        () async {
      final old = fromExtracted('news.example/old', now);
      File('${dir.path}/store.json').writeAsStringSync(jsonEncode({
        'version': 1,
        'articles': [GaplaiJson.article(old)],
      }));

      final store = await openStore();
      await store.flush();

      expect(store.articles.single.paragraphs, old.paragraphs);
      final main = File('${dir.path}/store.json').readAsStringSync();
      expect(main, isNot(contains('negotiating with')));
      final reopened = ArticleRepositoryImpl(await openStore());
      expect(
          reopened.byId('news.example/old')!.blocks,
          hasLength(
            old.blocks.length,
          ));
    });

    test('bỏ phần chữ (quá 50 bài, xóa bài) thì tệp riêng cũng bị xóa',
        () async {
      final store = await openStore();
      final repo = ArticleRepositoryImpl(store);
      await repo.saveContent(fromExtracted('news.example/a', now));
      await repo.saveContent(fromExtracted('news.example/b', now));
      final contentDir =
          Directory('${dir.path}/${GaplaiLocalStore.contentDirName}');
      expect(contentDir.listSync(), hasLength(2));

      await repo.delete('news.example/a');
      await store.flush();

      expect(contentDir.listSync(), hasLength(1));
    });

    test('tệp phần chữ hỏng: bài vẫn ở lịch sử, chỉ mất phần chữ', () async {
      final store = await openStore();
      await ArticleRepositoryImpl(store)
          .saveContent(fromExtracted('news.example/a', now));
      final contentDir =
          Directory('${dir.path}/${GaplaiLocalStore.contentDirName}');
      (contentDir.listSync().single as File).writeAsStringSync('{broken');

      final reopened = ArticleRepositoryImpl(await openStore());
      final article = reopened.byId('news.example/a')!;

      expect(article.hasContent, isFalse);
      expect(article.title, 'Cities rethink the office');
    });

    test('một lần ghi lỗi không chặn các lần ghi sau', () async {
      final store = await openStore();
      final repo = ArticleRepositoryImpl(store);
      // Chỗ của tệp tạm bị một thư mục chiếm: lần ghi này phải lỗi.
      final blocker = Directory('${dir.path}/store.json.tmp')..createSync();

      await expectLater(
        repo.saveContent(fromExtracted('news.example/a', now)),
        throwsA(isA<FileSystemException>()),
      );

      blocker.deleteSync();
      await repo.saveContent(fromExtracted('news.example/b', now));

      final reopened = ArticleRepositoryImpl(await openStore());
      expect(reopened.byId('news.example/a'), isNotNull);
      expect(reopened.byId('news.example/b'), isNotNull);
    });

    test('khối hỏng trong tệp bị bỏ qua thay vì làm sập', () {
      final article = GaplaiJson.articleFrom({
        'id': 'x',
        'paragraphs': ['One.'],
        'blocks': [
          {'k': 'paragraph', 'p': 0},
          {'k': 'paragraph', 'p': 7},
          {'k': 'nope'},
          'garbage',
        ],
        'links': [
          [0, 0, 3, 'https://a.example'],
          [9, 0, 3, 'https://b.example'],
        ],
      });

      expect(article.blocks, hasLength(1));
      expect(article.links, hasLength(1));
    });
  });
}
