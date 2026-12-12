import 'dart:convert';

import 'package:domain/domain.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

/// Tách nội dung chính của một trang web — requirements YC-1.5, YC-1.5a.
///
/// Cách làm theo hướng Readability, rút gọn cho Bản 0:
///
/// 1. Bỏ phần chắc chắn không phải nội dung: script, style, menu (`nav`),
///    đầu trang, chân trang, thanh bên (`aside`), nút, phần bị ẩn, và các khối
///    có lớp hoặc id gợi ý quảng cáo, bình luận, chia sẻ, bài liên quan…
/// 2. Chấm điểm: mỗi đoạn `<p>` đủ dài cộng điểm cho khối cha (và nửa điểm cho
///    khối ông); điểm nhân với (1 − mật độ link) để menu nhiều link bị loại.
/// 3. Lấy khối điểm cao nhất, cộng thêm các khối anh em đủ điểm.
/// 4. Đi qua khối đó, dựng [ContentBlock] theo YC-1.5a.
///
/// Không tách được (trả `null`) khi phần chữ quá ngắn — trang cần đăng nhập,
/// trang danh mục, trang chỉ có video… — để màn mở bài chuyển sang trang gốc
/// (YC-1.6).
///
/// Thuần Dart, không chạy JavaScript của trang và không tải thêm gì.
class ContentExtractor {
  const ContentExtractor();

  /// Tổng số ký tự chữ (không tính tiêu đề phụ) tối thiểu để coi là một bài.
  static const int minTextLength = 500;

  /// Chặn trang quá lớn làm chậm máy (NFR hiệu năng).
  static const int maxUnits = 3000;

  /// Bài dài hơn mức này (khoảng 20.000 từ — sách, trang tổng hợp) mở ở trang
  /// gốc: màn đọc dựng cả bài một lần, nên bài cỡ sách làm cuộn giật trên
  /// máy yếu (NFR-13). WebView của trang gốc chịu được trang dài.
  static const int maxTextLength = 120000;

  static final RegExp _unlikely = RegExp(
    r'(^|[\s_-])(ads?|advert\w*|banner|breadcrumbs?|combx|comments?|community|'
    r'cookie\w*|consent|disqus|extra|footer|gdpr|legends|masthead|menu|nav\w*|'
    r'newsletter|outbrain|pager|pagination|paywall|popup|promo\w*|related|'
    r'remark|replies|rss|share|sharing|shoutbox|sidebar|signup|skyscraper|'
    r'social|sponsor\w*|subscribe\w*|supplemental|taboola|tags?|toolbar|'
    r'widget|modal|login|byline-share|references?|reflist|navbox|catlinks|'
    r'editsection|footnotes?|citations?|bibliography|hatnote|byline|links|'
    r'dateline|timestamp|author-bio)($|[\s_-])',
    caseSensitive: false,
  );

  static final RegExp _maybe = RegExp(
    r'article|body|column|content|main|story|entry|post|text|prose',
    caseSensitive: false,
  );

  static final RegExp _positive = RegExp(
    r'article|body|content|entry|main|page|post|text|blog|story|prose',
    caseSensitive: false,
  );

  static final RegExp _negative = RegExp(
    r'hidden|banner|combx|comment|com-|contact|foot|footer|footnote|masthead|'
    r'media|meta|outbrain|promo|related|scroll|share|shoutbox|sidebar|'
    r'skyscraper|sponsor|shopping|tags|tool|widget|ad-',
    caseSensitive: false,
  );

  static final RegExp _videoHost = RegExp(
    r'youtube\.com|youtu\.be|vimeo\.com|dailymotion\.com|tiktok\.com|'
    r'player\.|video',
    caseSensitive: false,
  );

  static const Set<String> _removeTags = {
    'script',
    'style',
    'noscript',
    'template',
    'link',
    'meta',
    'svg',
    'canvas',
    'button',
    'input',
    'select',
    'textarea',
    'nav',
    'footer',
    'aside',
    'dialog',
    'menu',
  };

  static const Set<String> _blockTags = {
    'address',
    'article',
    'aside',
    'blockquote',
    'details',
    'dl',
    'div',
    'dd',
    'dt',
    'embed',
    'fieldset',
    'figure',
    'footer',
    'form',
    'h1',
    'h2',
    'h3',
    'h4',
    'h5',
    'h6',
    'header',
    'hr',
    'iframe',
    'img',
    'li',
    'main',
    'object',
    'ol',
    'p',
    'picture',
    'pre',
    'section',
    'table',
    'ul',
    'video',
    'audio',
  };

  ExtractedArticle? extract(String html, Uri baseUri) =>
      analyze(html, baseUri).article;

  /// Như [extract], kèm lý do khi không tách được.
  ({ExtractedArticle? article, NotReadableReason? reason}) analyze(
    String html,
    Uri baseUri,
  ) {
    final doc = html_parser.parse(html);
    // Đọc siêu dữ liệu trước khi dọn: JSON-LD nằm trong <script>.
    final meta = _readMeta(doc, baseUri);
    final ld = _readJsonLd(doc);

    if (_isIndexPage(meta, ld, baseUri)) {
      return (article: null, reason: NotReadableReason.indexPage);
    }

    final body = doc.body;
    ExtractedArticle? fromDom;
    var reason = NotReadableReason.noArticle;
    if (body != null) {
      _clean(body);
      final roots = _pickRoots(body);
      if (roots.isNotEmpty && _isLinkIndex(roots)) {
        reason = NotReadableReason.indexPage;
      } else if (roots.isNotEmpty) {
        final builder = _Builder(baseUri: baseUri, title: meta.title);
        for (final root in roots) {
          builder.walk(root);
        }
        fromDom = builder.build(
          title: meta.title.isNotEmpty
              ? meta.title
              : ld.headline ?? builder.firstHeading ?? '',
          siteName: meta.siteName,
          canonicalUrl: meta.canonical,
        );
      }
    }

    // Trang dựng bài bằng JavaScript thường vẫn khai báo toàn văn trong
    // JSON-LD (`articleBody`). Dùng khi phần lấy từ DOM thiếu rõ rệt — trừ khi
    // trang khai báo bài không mở tự do (`isAccessibleForFree: false`): không
    // vượt tường phí.
    final ldBody = ld.isFree ? ld.articleBody : null;
    final domLength = fromDom == null ? 0 : _textLength(fromDom);
    var result = fromDom;
    if (ldBody != null &&
        ldBody.length >= minTextLength &&
        domLength < ldBody.length * 0.5) {
      result = _fromArticleBody(
        ldBody,
        title: meta.title.isNotEmpty ? meta.title : ld.headline ?? '',
        siteName: meta.siteName,
        canonicalUrl: meta.canonical,
      );
    }

    if (result == null) {
      return (article: null, reason: reason);
    }
    final length = _textLength(result);
    if (length < minTextLength) {
      return (
        article: null,
        reason: reason == NotReadableReason.indexPage
            ? reason
            : NotReadableReason.noArticle,
      );
    }
    if (length > maxTextLength) {
      return (article: null, reason: NotReadableReason.tooLong);
    }

    return (article: result, reason: null);
  }

  static int _textLength(ExtractedArticle a) => <int>[
        for (final b in a.blocks)
          if (b.isText && b.kind != ContentBlockKind.heading)
            a.paragraphs[b.paragraph].length,
      ].fold<int>(0, (x, y) => x + y);

  // ---------------------------------------------------------------- JSON-LD

  static const Set<String> _articleTypes = {
    'article',
    'newsarticle',
    'blogposting',
    'report',
    'reportagenewsarticle',
    'analysisnewsarticle',
    'opinionnewsarticle',
    'reviewnewsarticle',
    'backgroundnewsarticle',
    'techarticle',
    'scholarlyarticle',
    'socialmediaposting',
    'liveblogposting',
  };

  static const Set<String> _indexTypes = {
    'collectionpage',
    'itemlist',
    'searchresultspage',
  };

  _JsonLd _readJsonLd(Document doc) {
    final objects = <Map<String, Object?>>[];
    void collect(Object? node) {
      if (node is List) {
        node.forEach(collect);
      } else if (node is Map) {
        final map = node.cast<String, Object?>();
        objects.add(map);
        collect(map['@graph']);
      }
    }

    for (final s in doc.querySelectorAll('script')) {
      if ((s.attributes['type'] ?? '').toLowerCase() != 'application/ld+json') {
        continue;
      }
      try {
        collect(jsonDecode(s.text));
      } on FormatException {
        // JSON-LD hỏng: bỏ qua, vẫn tách từ DOM.
      }
    }

    Set<String> typesOf(Map<String, Object?> o) {
      final t = o['@type'];
      final list = t is List ? t : [t];

      return {
        for (final v in list)
          if (v is String) v.toLowerCase(),
      };
    }

    final types = <String>{for (final o in objects) ...typesOf(o)};
    Map<String, Object?>? article;
    for (final o in objects) {
      if (typesOf(o).any(_articleTypes.contains)) {
        article = o;
        break;
      }
    }
    final body = article?['articleBody'];
    final free = article?['isAccessibleForFree'];
    final headline = article?['headline'];

    return _JsonLd(
      types: types,
      hasArticle: article != null,
      headline: headline is String ? _collapse(headline) : null,
      articleBody: body is String && body.trim().isNotEmpty ? body : null,
      isFree:
          !(free == false || (free is String && free.toLowerCase() == 'false')),
    );
  }

  /// Trang chủ, trang chuyên mục, trang danh sách: không phải một bài.
  bool _isIndexPage(_Meta meta, _JsonLd ld, Uri baseUri) {
    if (ld.hasArticle) {
      return false;
    }
    if (ld.types.any(_indexTypes.contains)) {
      return true;
    }
    final path = baseUri.path;

    return path.isEmpty || path == '/';
  }

  /// Bài dựng lại từ `articleBody`: đoạn theo dòng trống, hoặc theo dòng; một
  /// khối chữ liền thì chia theo câu cho dễ đọc.
  ExtractedArticle _fromArticleBody(
    String body, {
    required String title,
    String? siteName,
    String? canonicalUrl,
  }) {
    var parts = body
        .split(RegExp(r'\n\s*\n|\r?\n'))
        .map(_collapse)
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length == 1 && parts.single.length > 1200) {
      parts = _chunkBySentence(parts.single, 600);
    }

    return ExtractedArticle(
      title: title,
      paragraphs: List.unmodifiable(parts),
      blocks: List.unmodifiable([
        for (var i = 0; i < parts.length; i++)
          ContentBlock.text(ContentBlockKind.paragraph, i),
      ]),
      siteName: siteName,
      canonicalUrl: canonicalUrl,
    );
  }

  static List<String> _chunkBySentence(String text, int target) {
    final chunks = <String>[];
    final buffer = StringBuffer();
    for (final m
        in RegExp(r'[^.!?]+[.!?]+["”’)]*\s*|[^.!?]+$').allMatches(text)) {
      buffer.write(m.group(0));
      if (buffer.length >= target) {
        chunks.add(buffer.toString().trim());
        buffer.clear();
      }
    }
    if (buffer.toString().trim().isNotEmpty) {
      chunks.add(buffer.toString().trim());
    }

    return chunks;
  }

  // ------------------------------------------------------------------ meta

  _Meta _readMeta(Document doc, Uri baseUri) {
    String? metaContent(String key) {
      for (final m in doc.querySelectorAll('meta')) {
        final name = m.attributes['property'] ?? m.attributes['name'];
        if (name != null && name.toLowerCase() == key) {
          final content = _collapse(m.attributes['content'] ?? '');
          if (content.isNotEmpty) {
            return content;
          }
        }
      }

      return null;
    }

    final siteName = metaContent('og:site_name');
    var title = metaContent('og:title') ?? metaContent('twitter:title') ?? '';
    if (title.isEmpty) {
      title = _collapse(doc.querySelector('title')?.text ?? '');
      // "Tên bài | Tên báo" → "Tên bài": lấy phần dài nhất.
      final parts = title
          .split(RegExp(r'\s[|\-–—·»]\s'))
          .map((p) => p.trim())
          .where((p) => p.isNotEmpty)
          .toList();
      if (parts.length > 1) {
        parts.sort((a, b) => b.length.compareTo(a.length));
        title = parts.first;
      }
    }
    if (title.isEmpty) {
      title = _collapse(doc.querySelector('h1')?.text ?? '');
    }

    String? canonical;
    for (final l in doc.querySelectorAll('link')) {
      final rel = (l.attributes['rel'] ?? '').toLowerCase();
      if (rel.split(RegExp(r'\s+')).contains('canonical')) {
        canonical = _absolute(baseUri, l.attributes['href']);
        break;
      }
    }

    return _Meta(title: title, siteName: siteName, canonical: canonical);
  }

  // ----------------------------------------------------------------- dọn

  void _clean(Element body) {
    for (final e in body.querySelectorAll('*').toList()) {
      if (e.parent == null && e != body) {
        // Đã bị gỡ cùng với tổ tiên.
        continue;
      }
      final tag = e.localName ?? '';
      if (_removeTags.contains(tag) || _isHidden(e)) {
        e.remove();
        continue;
      }
      // Đầu trang ngoài thân bài thường là menu; đầu trang trong <article>
      // thì giữ (có thể chứa tiêu đề phụ).
      if (tag == 'header' && _closest(e, 'article') == null) {
        e.remove();
        continue;
      }
      if (tag == 'body' ||
          tag == 'article' ||
          tag == 'main' ||
          tag == 'a' ||
          tag == 'p' ||
          tag == 'pre' ||
          tag == 'table' ||
          tag == 'figure') {
        continue;
      }
      // Trang dựng bằng React/Next.js (BBC…) đặt tên khối ở `data-component`,
      // `data-testid` thay vì `class`.
      final hint = '${e.className} ${e.id} ${e.attributes['role'] ?? ''} '
          '${e.attributes['data-component'] ?? ''} '
          '${e.attributes['data-testid'] ?? ''}';
      if (hint.trim().isEmpty) {
        continue;
      }
      if (_unlikely.hasMatch(hint) &&
          !_maybe.hasMatch(hint) &&
          e.querySelector('article') == null &&
          !_holdsProse(e)) {
        e.remove();
      }
    }
    _removeTeaserGrids(body);
  }

  /// Khối chứa nhiều đoạn văn thật, ít link: là nội dung, dù tên class gợi ý
  /// quảng cáo (VnExpress đặt thân bài trong `block_ads_connect` — nơi chèn
  /// quảng cáo vào giữa bài).
  static bool _holdsProse(Element e) {
    var count = 0;
    var length = 0;
    for (final p in e.querySelectorAll('p')) {
      final text = _collapse(p.text);
      if (text.length >= 60) {
        count++;
        length += text.length;
      }
    }

    return count >= 3 && length >= 500 && _linkDensity(e) < 0.3;
  }

  /// Lưới thẻ giới thiệu bài khác ("Tin liên quan", "Đọc nhiều"): từ 3 thẻ
  /// anh em cùng thẻ HTML và cùng class trở lên, mỗi thẻ ngắn và trỏ tới một
  /// bài khác. Đoạn tóm tắt trong thẻ làm bộ chấm điểm tưởng là thân bài
  /// (Znews dùng `<article class="article-item">`).
  static void _removeTeaserGrids(Element body) {
    final groups = <Element>{};
    for (final parent in body.querySelectorAll('*')) {
      final byKey = <String, List<Element>>{};
      for (final child in parent.children) {
        final tag = child.localName ?? '';
        if (!const {'article', 'div', 'li', 'section'}.contains(tag)) {
          continue;
        }
        // Gom theo class đầu: các thẻ cùng lưới thường khác nhau ở class phụ
        // (`article-item type-text`, `article-item type-picture short`).
        final first = child.classes.isEmpty ? '' : child.classes.first;
        byKey.putIfAbsent('$tag.$first', () => []).add(child);
      }
      for (final list in byKey.values) {
        if (list.length < 3) {
          continue;
        }
        final cards = list.where(_isTeaser).length;
        if (cards >= 3 && cards >= list.length * 0.6) {
          groups.addAll(list.where(_isTeaser));
        }
      }
    }
    for (final card in groups) {
      card.remove();
    }
  }

  static bool _isTeaser(Element e) {
    final text = _collapse(e.text);
    if (text.isEmpty || text.length > 400) {
      return false;
    }
    final links = e.querySelectorAll('a[href]');
    if (links.isEmpty) {
      return false;
    }
    // Thẻ có tiêu đề là link (hoặc ảnh đại diện là link) và ít chữ ngoài đó.
    final linkedTitle = links.any((a) => _collapse(a.text).length >= 20) ||
        e.querySelector('a img') != null;

    return linkedTitle && e.querySelectorAll('p').length <= 5;
  }

  bool _isHidden(Element e) {
    if (e.attributes.containsKey('hidden')) {
      return true;
    }
    if ((e.attributes['aria-hidden'] ?? '').toLowerCase() == 'true' &&
        e.localName != 'img') {
      return true;
    }
    final style =
        (e.attributes['style'] ?? '').replaceAll(' ', '').toLowerCase();

    return style.contains('display:none') ||
        style.contains('visibility:hidden');
  }

  // --------------------------------------------------------------- chấm điểm

  List<Element> _pickRoots(Element body) {
    final roots = _scoreRoots(body);

    return _preferDenseRoot(body, roots);
  }

  /// Khối nhỏ nhất chứa phần lớn chữ văn xuôi của trang. Dùng thay kết quả
  /// chấm điểm khi kết quả đó chỉ chứa ít văn xuôi — xảy ra khi đoạn văn bị
  /// rải mỗi đoạn một khối cha (bài ảnh đặt mỗi chú thích trong một ô bảng,
  /// đã gặp ở Znews), nên không khối nào được dồn đủ điểm.
  List<Element> _preferDenseRoot(Element body, List<Element> roots) {
    final memo = <Element, int>{};
    int prose(Element e) => memo.putIfAbsent(e, () {
          final tag = e.localName;
          if (tag == 'p' || (tag == 'td' && e.querySelector('p') == null)) {
            final text = _collapse(e.text);
            if (text.length < 25 || _linkDensity(e) > 0.5) {
              return 0;
            }

            return text.length;
          }

          return e.children.fold<int>(0, (s, c) => s + prose(c));
        });

    final total = prose(body);
    if (total < minTextLength) {
      return roots;
    }

    Element descend(double share) {
      var node = body;
      while (true) {
        Element? next;
        for (final c in node.children) {
          if (prose(c) >= total * share) {
            next = c;
            break;
          }
        }
        if (next == null) {
          return node;
        }
        node = next;
      }
    }

    // Chấm điểm chọn khối quá hẹp (bỏ sót phần lớn văn xuôi).
    final inRoots = roots.fold<int>(0, (s, r) => s + prose(r));
    if (inRoots < total * 0.5) {
      final dense = descend(0.75);

      return dense == body ? roots : [dense];
    }

    // Chấm điểm chọn khối quá rộng (bao cả khung trang): thu hẹp xuống khối
    // dày đặc nằm bên trong, khi khối đó vẫn giữ gần hết văn xuôi.
    // Chỉ thu hẹp khi phần bị bỏ ra chủ yếu là link (menu, bài liên quan,
    // chân trang) — để không mất đoạn sapo hay tiêu đề phụ nằm ngoài khối
    // thân bài, vốn ít link.
    final dense = descend(0.75);
    if (dense != body && !roots.contains(dense)) {
      for (final root in roots) {
        if (!_contains(root, dense)) {
          continue;
        }
        final outsideText =
            _collapse(root.text).length - _collapse(dense.text).length;
        final outsideLinks = _linkText(root) - _linkText(dense);
        if (outsideText > 0 && outsideLinks / outsideText > 0.35) {
          return [dense];
        }
      }
    }

    return roots;
  }

  List<Element> _scoreRoots(Element body) {
    final scores = <Element, double>{};

    double initial(Element e) {
      var score = 0.0;
      switch (e.localName) {
        case 'article':
          score += 10;
        case 'main':
        case 'div':
        case 'section':
          score += 5;
        case 'pre':
        case 'td':
        case 'blockquote':
          score += 3;
        case 'form':
        case 'ol':
        case 'ul':
        case 'dl':
        case 'li':
          score -= 3;
      }
      final hint = '${e.className} ${e.id}';
      if (_positive.hasMatch(hint)) {
        score += 25;
      }
      if (_negative.hasMatch(hint)) {
        score -= 25;
      }

      return score;
    }

    for (final p in body.querySelectorAll('p, pre, td')) {
      final text = _collapse(p.text);
      if (text.length < 25) {
        continue;
      }
      final score =
          1 + ','.allMatches(text).length + (text.length / 100).clamp(0, 3);
      final parent = p.parent;
      if (parent == null) {
        continue;
      }
      scores[parent] = (scores[parent] ?? initial(parent)) + score;
      final grand = parent.parent;
      if (grand != null) {
        scores[grand] = (scores[grand] ?? initial(grand)) + score / 2;
      }
    }

    if (scores.isEmpty) {
      // Trang không dùng <p>: thử <article> hoặc <main>, rồi cả thân trang.
      final fallback =
          body.querySelector('article') ?? body.querySelector('main') ?? body;

      return [fallback];
    }

    Element? top;
    var topScore = double.negativeInfinity;
    scores.forEach((e, s) {
      final adjusted = s * (1 - _linkDensity(e));
      scores[e] = adjusted;
      if (adjusted > topScore) {
        topScore = adjusted;
        top = e;
      }
    });

    var best = top!;

    // Nhiều ứng viên gần bằng điểm cao nhất cùng nằm trong một khối tổ tiên
    // (bài chia thành nhiều phần): lấy khối tổ tiên đó.
    final ranked = scores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final close = [
      for (final e in ranked.take(5))
        if (e.value >= topScore * 0.75) e.key,
    ];
    if (close.length >= 3) {
      var ancestor = best.parent;
      while (ancestor != null && ancestor.localName != 'body') {
        final a = ancestor;
        if (close.where((c) => _contains(a, c)).length >= 3) {
          best = a;
          break;
        }
        ancestor = ancestor.parent;
      }
    }

    // Mục con lồng trong mục cha (Wikipedia, nhiều blog dùng <section> lồng
    // nhau): lên tới mục ngoài cùng để gom được các mục anh em.
    while (best.localName == 'section' && best.parent?.localName == 'section') {
      best = best.parent!;
    }

    final parent = best.parent;
    if (parent == null || best.localName == 'body') {
      return [best];
    }

    // Anh em cùng cha đủ điểm cũng là thân bài (bài chia thành nhiều khối).
    final threshold = topScore * 0.2 < 10 ? 10 : topScore * 0.2;
    final roots = <Element>[];
    for (final sibling in parent.children) {
      if (sibling == best) {
        roots.add(sibling);
        continue;
      }
      final score = scores[sibling];
      if (score != null && score >= threshold) {
        roots.add(sibling);
        continue;
      }
      // Các <section> của cùng một bài: chỉ cần có chữ thật, ít link. Không
      // áp dụng cho <div>, <article>: trang danh mục xếp các bài giới thiệu
      // thành một dãy khối giống nhau, và trang đó phải mở ở trang gốc.
      final sameKind = best.localName == 'section' &&
          sibling.localName == 'section' &&
          sibling.className == best.className;
      if (sameKind &&
          _collapse(sibling.text).length > 80 &&
          _linkDensity(sibling) < 0.25) {
        roots.add(sibling);
        continue;
      }
      if (sibling.localName == 'p') {
        final text = _collapse(sibling.text);
        final density = _linkDensity(sibling);
        if ((text.length > 80 && density < 0.25) ||
            (text.isNotEmpty &&
                density == 0 &&
                RegExp(r'\.( |$)').hasMatch(text))) {
          roots.add(sibling);
        }
      }
    }

    return roots;
  }

  /// Trang danh mục (trang chủ báo, danh sách bài của blog): phần lớn chữ
  /// nằm trong link tới bài khác. Không phải một bài — mở ở trang gốc (YC-1.6).
  static bool _isLinkIndex(List<Element> roots) {
    var text = 0;
    var linked = 0;
    for (final root in roots) {
      text += _collapse(root.text).length;
      for (final a in root.querySelectorAll('a')) {
        linked += _collapse(a.text).length;
      }
    }

    return text > 0 && linked / text > 0.5;
  }

  static int _linkText(Element e) => e
      .querySelectorAll('a')
      .fold<int>(0, (s, a) => s + _collapse(a.text).length);

  static bool _contains(Element ancestor, Element node) {
    Element? current = node;
    while (current != null) {
      if (current == ancestor) {
        return true;
      }
      current = current.parent;
    }

    return false;
  }

  static double _linkDensity(Element e) {
    final length = _collapse(e.text).length;
    if (length == 0) {
      return 0;
    }
    var linkLength = 0;
    for (final a in e.querySelectorAll('a')) {
      linkLength += _collapse(a.text).length;
    }

    return linkLength / length;
  }

  static Element? _closest(Element e, String tag) {
    Element? node = e.parent;
    while (node != null) {
      if (node.localName == tag) {
        return node;
      }
      node = node.parent;
    }

    return null;
  }
}

class _Meta {
  const _Meta({required this.title, this.siteName, this.canonical});

  final String title;
  final String? siteName;
  final String? canonical;
}

/// Những gì trang tự khai báo trong JSON-LD (schema.org).
class _JsonLd {
  const _JsonLd({
    required this.types,
    required this.hasArticle,
    required this.isFree,
    this.headline,
    this.articleBody,
  });

  final Set<String> types;
  final bool hasArticle;

  /// `false` khi trang khai báo `isAccessibleForFree: false` (bài trả phí).
  final bool isFree;
  final String? headline;
  final String? articleBody;
}

/// Dựng danh sách khối từ cây DOM đã dọn.
class _Builder {
  _Builder({required this.baseUri, required this.title});

  final Uri baseUri;
  final String title;

  final List<String> _paragraphs = [];
  final List<ContentBlock> _blocks = [];
  final List<TextLink> _links = [];
  final Set<String> _seenImages = {};
  String? firstHeading;

  bool get _full => _paragraphs.length >= ContentExtractor.maxUnits;

  ExtractedArticle build({
    required String title,
    String? siteName,
    String? canonicalUrl,
  }) {
    // Tiêu đề phụ không còn nội dung nào theo sau (mục "Tham khảo", "Liên
    // kết ngoài" đã bị dọn): bỏ.
    final blocks = <ContentBlock>[];
    for (var i = 0; i < _blocks.length; i++) {
      final b = _blocks[i];
      if (b.kind == ContentBlockKind.heading) {
        final next = _nextNonHeading(i);
        final nextHeading = i + 1 < _blocks.length &&
                _blocks[i + 1].kind == ContentBlockKind.heading
            ? _blocks[i + 1]
            : null;
        if (next == null ||
            (nextHeading != null && nextHeading.level <= b.level)) {
          continue;
        }
      }
      blocks.add(b);
    }

    // Đánh lại chỉ số chữ để phần chữ chỉ gồm những gì hiện trên màn, theo
    // đúng thứ tự đọc.
    final remap = <int, int>{};
    final paragraphs = <String>[];
    int map(int old) {
      if (old < 0) {
        return old;
      }

      return remap.putIfAbsent(old, () {
        paragraphs.add(_paragraphs[old]);

        return paragraphs.length - 1;
      });
    }

    final mapped = [
      for (final b in blocks)
        switch (b.kind) {
          ContentBlockKind.table => ContentBlock.table([
              for (final row in b.rows) [for (final c in row) map(c)],
            ]),
          _ when b.isText => ContentBlock.text(
              b.kind,
              map(b.paragraph),
              level: b.level,
              ordinal: b.ordinal,
            ),
          _ => b,
        },
    ];
    final links = [
      for (final l in _links)
        if (remap[l.paragraph] case final p?)
          TextLink(paragraph: p, start: l.start, end: l.end, href: l.href),
    ];

    return ExtractedArticle(
      title: title,
      paragraphs: List.unmodifiable(paragraphs),
      blocks: List.unmodifiable(mapped),
      links: List.unmodifiable(links),
      siteName: siteName,
      canonicalUrl: canonicalUrl,
    );
  }

  /// Khối đầu tiên sau [i] không phải tiêu đề phụ, hoặc `null`.
  ContentBlock? _nextNonHeading(int i) {
    for (var j = i + 1; j < _blocks.length; j++) {
      if (_blocks[j].kind != ContentBlockKind.heading) {
        return _blocks[j];
      }
    }

    return null;
  }

  void walk(Node node, {int listDepth = 0}) {
    if (_full) {
      return;
    }
    if (node is Text) {
      _addInline([node], ContentBlockKind.paragraph);

      return;
    }
    if (node is! Element) {
      return;
    }

    final tag = node.localName ?? '';
    // Dòng chỉ có thời điểm đăng ("7 hours ago"): siêu dữ liệu, không phải
    // nội dung bài.
    if (tag == 'time' || _onlyTime(node)) {
      return;
    }
    // Link bọc cả khối (tiêu đề, đoạn tóm tắt, "Read more"): thẻ giới thiệu
    // bài khác chèn giữa bài (đã gặp ở The Guardian). Link chỉ bọc ảnh thì
    // vẫn là ảnh của bài.
    if (tag == 'a' && _isLinkCard(node)) {
      return;
    }
    switch (tag) {
      case 'h1':
      case 'h2':
      case 'h3':
      case 'h4':
      case 'h5':
      case 'h6':
        final text = _collapse(node.text);
        // Tiêu đề bài đã hiện ở đầu màn đọc: không lặp lại.
        if (text.isEmpty || _sameText(text, title)) {
          firstHeading ??= text.isEmpty ? null : text;

          return;
        }
        firstHeading ??= text;
        _addInline(
          node.nodes,
          ContentBlockKind.heading,
          level: tag == 'h1' ? 2 : int.parse(tag.substring(1)),
        );
      case 'p':
        _addInline(node.nodes, ContentBlockKind.paragraph);
      case 'blockquote':
        if (_hasBlockChild(node)) {
          for (final child in node.nodes) {
            if (child is Element && child.localName == 'p') {
              _addInline(child.nodes, ContentBlockKind.quote);
            } else {
              walk(child, listDepth: listDepth);
            }
          }
        } else {
          _addInline(node.nodes, ContentBlockKind.quote);
        }
      case 'ul':
      case 'ol':
        _walkList(node, listDepth, ordered: tag == 'ol');
      case 'pre':
        final code = node.text.replaceAll('\r\n', '\n').trimRight();
        if (code.trim().isNotEmpty) {
          _blocks.add(ContentBlock.code(code));
        }
      case 'table':
        _walkTable(node, listDepth);
      case 'figure':
        _walkFigure(node);
      case 'img':
        _addImage(node);
      case 'picture':
        final img = node.querySelector('img');
        if (img != null) {
          _addImage(img);
        }
      case 'iframe':
      case 'embed':
      case 'object':
        final src = node.attributes['src'] ?? node.attributes['data'] ?? '';
        _addEmbed(
          ContentExtractor._videoHost.hasMatch(src)
              ? EmbedKind.video
              : EmbedKind.embed,
        );
      case 'video':
        _addEmbed(EmbedKind.video);
      case 'audio':
        _addEmbed(EmbedKind.embed);
      case 'form':
        _addEmbed(EmbedKind.form);
      case 'br':
      case 'hr':
        return;
      default:
        if (_hasBlockChild(node)) {
          _walkMixed(node, listDepth);
        } else {
          _addInline(node.nodes, ContentBlockKind.paragraph);
        }
    }
  }

  /// Khối có cả chữ trần lẫn khối con: gom các đoạn chữ trần liền nhau thành
  /// một đoạn văn, khối con thì đi tiếp.
  void _walkMixed(Element node, int listDepth) {
    final run = <Node>[];
    void flush() {
      if (run.isNotEmpty) {
        _addInline(List.of(run), ContentBlockKind.paragraph);
        run.clear();
      }
    }

    for (final child in node.nodes) {
      final isBlock = child is Element &&
          (ContentExtractor._blockTags.contains(child.localName) ||
              _hasBlockChild(child));
      if (isBlock) {
        flush();
        walk(child, listDepth: listDepth);
      } else {
        run.add(child);
      }
    }
    flush();
  }

  void _walkList(Element list, int depth, {required bool ordered}) {
    var ordinal = int.tryParse(list.attributes['start'] ?? '') ?? 1;
    for (final li in list.children) {
      if (li.localName != 'li') {
        walk(li, listDepth: depth);
        continue;
      }
      // Chữ của mục (trừ danh sách con), rồi tới danh sách con lồng sâu hơn.
      final inline = <Node>[];
      final nested = <Element>[];
      for (final child in li.nodes) {
        if (child is Element &&
            (child.localName == 'ul' || child.localName == 'ol')) {
          nested.add(child);
        } else if (child is Element && child.localName == 'p') {
          inline
            ..addAll(child.nodes)
            ..add(Text(' '));
        } else {
          inline.add(child);
        }
      }
      _addInline(
        inline,
        ContentBlockKind.listItem,
        level: depth,
        ordinal: ordered ? ordinal : null,
      );
      ordinal++;
      for (final sub in nested) {
        _walkList(sub, depth + 1, ordered: sub.localName == 'ol');
      }
    }
  }

  void _walkTable(Element table, int listDepth) {
    final rows = <List<Element>>[];
    for (final tr in table.querySelectorAll('tr')) {
      // Bỏ hàng của bảng lồng bên trong: chúng thuộc ô của bảng ngoài.
      if (ContentExtractor._closest(tr, 'table') != table) {
        continue;
      }
      final cells = tr.children
          .where((c) => c.localName == 'td' || c.localName == 'th')
          .toList();
      if (cells.isNotEmpty) {
        rows.add(cells);
      }
    }

    final columns = rows.fold<int>(0, (m, r) => r.length > m ? r.length : m);
    // Bảng dàn trang (một cột, hoặc ô chứa cả khối nội dung): đọc như khối
    // thường, không vẽ khung bảng.
    final isLayout = columns <= 1 ||
        rows.any((r) => r.any((c) => c.querySelector('p, div, table') != null));
    if (isLayout) {
      for (final r in rows) {
        for (final c in r) {
          _walkMixed(c, listDepth);
        }
      }

      return;
    }

    final grid = <List<int>>[];
    for (final r in rows.take(200)) {
      grid.add([
        for (final c in r) _addUnit(c.nodes) ?? -1,
      ]);
    }
    if (grid.any((r) => r.any((i) => i >= 0))) {
      _blocks.add(ContentBlock.table(grid));
    }
  }

  void _walkFigure(Element figure) {
    final figcaption = figure.querySelector('figcaption');
    final caption = _collapse(figcaption?.text ?? '');
    final img = figure.querySelector('img');
    if (img != null) {
      // Bài ảnh (photo story): chú thích chứa cả đoạn văn của bài. Hiện như
      // đoạn văn để tra, tô được — không nhét vào dòng chú thích nhỏ.
      final isProse = figcaption != null &&
          (figcaption.querySelectorAll('p').length >= 2 ||
              caption.length >= 200);
      if (isProse) {
        _addImage(img);
        _walkMixed(figcaption, 0);
      } else {
        _addImage(img, caption: caption);
      }

      return;
    }
    if (figure.querySelector('iframe, video, embed, object') != null) {
      final src = figure.querySelector('iframe')?.attributes['src'] ?? '';
      _addEmbed(
        figure.querySelector('video') != null ||
                ContentExtractor._videoHost.hasMatch(src)
            ? EmbedKind.video
            : EmbedKind.embed,
      );

      return;
    }
    for (final child in figure.nodes) {
      if (child is Element && child.localName == 'figcaption') {
        continue;
      }
      walk(child);
    }
  }

  void _addImage(Element img, {String caption = ''}) {
    final src = _imageSource(img);
    if (src == null || !_seenImages.add(src)) {
      return;
    }
    final width = int.tryParse(img.attributes['width'] ?? '');
    final height = int.tryParse(img.attributes['height'] ?? '');
    // Ảnh đếm lượt xem, biểu tượng nhỏ: không phải ảnh của bài.
    if ((width != null && width < 40) || (height != null && height < 40)) {
      return;
    }
    _blocks.add(ContentBlock.image(
      src,
      caption: caption,
      width: width,
      height: height,
    ));
  }

  String? _imageSource(Element img) {
    final candidates = <String?>[
      img.attributes['data-src'],
      img.attributes['data-lazy-src'],
      img.attributes['data-original'],
      _largestFromSrcset(img.attributes['srcset']),
      _largestFromSrcset(img.attributes['data-srcset']),
      img.attributes['src'],
    ];
    for (final c in candidates) {
      final url = _absolute(baseUri, c);
      if (url != null) {
        return url;
      }
    }

    return null;
  }

  static String? _largestFromSrcset(String? srcset) {
    if (srcset == null || srcset.trim().isEmpty) {
      return null;
    }
    String? best;
    var bestWidth = -1.0;
    for (final part in srcset.split(',')) {
      final bits = part.trim().split(RegExp(r'\s+'));
      if (bits.isEmpty || bits.first.isEmpty) {
        continue;
      }
      final descriptor = bits.length > 1 ? bits[1] : '1x';
      final value =
          double.tryParse(descriptor.replaceAll(RegExp('[wx]'), '')) ?? 1;
      if (value > bestWidth) {
        bestWidth = value;
        best = bits.first;
      }
    }

    return best;
  }

  void _addEmbed(EmbedKind kind) {
    // Nhiều khung nhúng liền nhau chỉ cần một dòng ghi chú.
    final last = _blocks.isEmpty ? null : _blocks.last;
    if (last != null &&
        last.kind == ContentBlockKind.embed &&
        last.embedKind == kind) {
      return;
    }
    _blocks.add(ContentBlock.embed(kind));
  }

  void _addInline(
    List<Node> nodes,
    ContentBlockKind kind, {
    int level = 0,
    int? ordinal,
  }) {
    // Ảnh nằm trong đoạn: hiện ngay sau đoạn.
    final images = <Element>[];
    final index = _addUnit(
      nodes,
      images: images,
      dropLinkList: true,
      // Mục danh sách gần như toàn là link ("Xem thêm", "Liên kết ngoài",
      // danh mục bài): là điều hướng, không phải nội dung.
      dropLinkOnly: kind == ContentBlockKind.listItem,
    );
    if (index != null) {
      _blocks.add(
        ContentBlock.text(kind, index, level: level, ordinal: ordinal),
      );
    }
    for (final img in images) {
      _addImage(img);
    }
  }

  /// Thêm một đơn vị chữ; trả chỉ số, hoặc `null` khi không có chữ.
  int? _addUnit(
    List<Node> nodes, {
    List<Element>? images,
    bool dropLinkList = false,
    bool dropLinkOnly = false,
  }) {
    final buffer = StringBuffer();
    final links = <(int, int, String)>[];

    void append(String raw) {
      var text = raw.replaceAll(' ', ' ').replaceAll(_whitespace, ' ');
      final current = buffer.toString();
      if (current.isEmpty || current.endsWith(' ') || current.endsWith('\n')) {
        text = text.replaceFirst(RegExp('^ +'), '');
      }
      buffer.write(text);
    }

    void visit(Node n) {
      if (n is Text) {
        append(n.text);

        return;
      }
      if (n is! Element) {
        return;
      }
      switch (n.localName) {
        case 'br':
          final current = buffer.toString().trimRight();
          buffer
            ..clear()
            ..write(current)
            ..write('\n');
          return;
        case 'img':
          images?.add(n);
          return;
        case 'picture':
          final img = n.querySelector('img');
          if (img != null) {
            images?.add(img);
          }
          return;
        case 'a':
          final href = _absolute(baseUri, n.attributes['href']);
          final start = buffer.length;
          for (final c in n.nodes) {
            visit(c);
          }
          if (href != null && buffer.length > start) {
            links.add((start, buffer.length, href));
          }
          return;
      }
      for (final c in n.nodes) {
        visit(c);
      }
    }

    for (final n in nodes) {
      visit(n);
    }

    final raw = buffer.toString();
    final leading = raw.length - raw.trimLeft().length;
    final text = raw.trim();
    if (text.isEmpty) {
      return null;
    }

    // Dòng toàn link ngắn ("Đọc thêm: …", danh sách bài liên quan) không phải
    // nội dung bài.
    final linked = links.fold<int>(0, (s, l) => s + (l.$2 - l.$1));
    final density = linked / text.length;
    if (dropLinkList &&
        text.length < 120 &&
        density > 0.8 &&
        links.length > 1) {
      return null;
    }
    if (dropLinkOnly && text.length < 200 && density > 0.8) {
      return null;
    }

    // Dòng chỉ có ngày giờ ("Thứ sáu, 16/10/2026 08:54 (GMT+7)", "06:00
    // 12/10/2026") hoặc chỉ có số đếm: siêu dữ liệu, không phải nội dung.
    if (dropLinkList && _isStampOnly(text)) {
      return null;
    }

    final index = _paragraphs.length;
    _paragraphs.add(text);
    for (final (start, end, href) in links) {
      final s = (start - leading).clamp(0, text.length);
      final e = (end - leading).clamp(0, text.length);
      if (e > s) {
        _links.add(TextLink(paragraph: index, start: s, end: e, href: href));
      }
    }

    return index;
  }

  static final RegExp _stampWords = RegExp(
    r'thứ (hai|ba|tư|năm|sáu|bảy)|chủ nhật|gmt|utc|\b(am|pm)\b|'
    r'\b(mon|tue|wed|thu|fri|sat|sun)[a-z]*\b|'
    r'\b(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\b',
    caseSensitive: false,
  );

  static bool _isLinkCard(Element a) {
    const media = {'img', 'picture', 'figure', 'source'};

    return a.querySelectorAll('*').any(
          (e) =>
              ContentExtractor._blockTags.contains(e.localName) &&
              !media.contains(e.localName),
        );
  }

  static bool _isStampOnly(String text) {
    if (text.length > 60) {
      return false;
    }
    final rest = text.replaceAll(_stampWords, '');

    return RegExp(r'\d').hasMatch(rest) &&
        RegExp(r'^[\d\s/:.,()+\-]+$').hasMatch(rest);
  }

  static bool _onlyTime(Element e) {
    final time = e.querySelector('time');
    if (time == null) {
      return false;
    }

    return _collapse(e.text) == _collapse(time.text);
  }

  static bool _hasBlockChild(Element e) => e.children.any(
        (c) =>
            ContentExtractor._blockTags.contains(c.localName) ||
            _hasBlockChild(c),
      );

  static bool _sameText(String a, String b) {
    String norm(String s) =>
        s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '');

    return norm(a).isNotEmpty && norm(a) == norm(b);
  }
}

final RegExp _whitespace = RegExp(r'[ \t\r\n\f]+');

String _collapse(String s) =>
    s.replaceAll(' ', ' ').replaceAll(_whitespace, ' ').trim();

/// Link tuyệt đối http(s) từ [href]; `null` với link trong trang (`#…`),
/// `javascript:`, `mailto:`, `data:`…
String? _absolute(Uri base, String? href) {
  final value = href?.trim();
  if (value == null || value.isEmpty || value.startsWith('#')) {
    return null;
  }
  final uri = Uri.tryParse(value);
  if (uri == null) {
    return null;
  }
  final resolved = base.resolveUri(uri);
  if (resolved.scheme != 'http' && resolved.scheme != 'https') {
    return null;
  }
  if (resolved.removeFragment() == base.removeFragment() && uri.hasFragment) {
    return null;
  }

  return resolved.toString();
}
