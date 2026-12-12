/// Danh sách trang thử tương thích (xem `site_compatibility_test.dart`).
///
/// `articlePattern` chỉ dùng để TÌM link bài trên trang chủ cho bộ thử — bộ
/// tách của ứng dụng không có quy tắc riêng cho từng trang.
class SiteCase {
  const SiteCase({
    required this.id,
    required this.group,
    required this.indexPages,
    required this.articlePattern,
    this.articles = const [],
    this.pattern = '',
  });

  final String id;

  /// `vi` hoặc `en` — để chấm dấu tiếng Việt và dòng rác theo ngôn ngữ.
  final String group;
  final List<String> indexPages;
  final RegExp articlePattern;

  /// Link bài cố định (thử trước link tìm được).
  final List<String> articles;

  /// Kiểu kỹ thuật đáng chú ý của trang, nếu đã biết.
  final String pattern;
}

final List<SiteCase> siteMatrix = [
  // ------------------------------------------------------------ Việt Nam
  SiteCase(
    id: 'vnexpress',
    group: 'vi',
    indexPages: const [
      'https://vnexpress.net/',
      'https://vnexpress.net/the-gioi',
      'https://vnexpress.net/so-hoa',
      'https://vnexpress.net/the-thao',
    ],
    articlePattern: RegExp(r'^https://vnexpress\.net/[a-z0-9-]+-\d{6,}\.html$'),
  ),
  SiteCase(
    id: 'tuoitre',
    group: 'vi',
    indexPages: const [
      'https://tuoitre.vn/',
      'https://tuoitre.vn/the-gioi.htm'
    ],
    articlePattern: RegExp(r'^https://tuoitre\.vn/[a-z0-9-]+-\d{12,}\.htm$'),
  ),
  SiteCase(
    id: 'thanhnien',
    group: 'vi',
    indexPages: const [
      'https://thanhnien.vn/',
      'https://thanhnien.vn/the-gioi.htm'
    ],
    articlePattern: RegExp(r'^https://thanhnien\.vn/[a-z0-9-]+-\d{12,}\.htm$'),
  ),
  SiteCase(
    id: 'dantri',
    group: 'vi',
    indexPages: const [
      'https://dantri.com.vn/',
      'https://dantri.com.vn/the-gioi.htm'
    ],
    articlePattern:
        RegExp(r'^https://dantri\.com\.vn/[a-z0-9-]+/[a-z0-9-]+-\d{14,}\.htm$'),
  ),
  SiteCase(
    id: 'vietnamnet',
    group: 'vi',
    indexPages: const [
      'https://vietnamnet.vn/',
      'https://vietnamnet.vn/the-gioi'
    ],
    articlePattern: RegExp(r'^https://vietnamnet\.vn/[a-z0-9-]+-\d{6,}\.html$'),
  ),
  SiteCase(
    id: 'nhandan',
    group: 'vi',
    indexPages: const ['https://nhandan.vn/', 'https://nhandan.vn/thegioi/'],
    articlePattern: RegExp(r'^https://nhandan\.vn/[a-z0-9-]+-post\d+\.html$'),
  ),
  SiteCase(
    id: 'vov',
    group: 'vi',
    indexPages: const ['https://vov.vn/', 'https://vov.vn/the-gioi'],
    articlePattern:
        RegExp(r'^https://vov\.vn/[a-z0-9-]+/[a-z0-9/-]*-post\d+\.vov$'),
  ),
  SiteCase(
    id: 'znews',
    group: 'vi',
    indexPages: const ['https://znews.vn/', 'https://znews.vn/the-gioi.html'],
    articlePattern: RegExp(r'^https://znews\.vn/[a-z0-9-]+-post\d+\.html$'),
  ),
  // ------------------------------------------------------------ quốc tế
  SiteCase(
    id: 'reuters',
    group: 'en',
    indexPages: const ['https://www.reuters.com/world/'],
    articlePattern: RegExp(
      r'^https://www\.reuters\.com/[a-z-]+/[a-z0-9/-]+-\d{4}-\d{2}-\d{2}/$',
    ),
  ),
  SiteCase(
    id: 'apnews',
    group: 'en',
    indexPages: const ['https://apnews.com/', 'https://apnews.com/world-news'],
    articlePattern: RegExp(r'^https://apnews\.com/article/[a-z0-9-]+$'),
  ),
  SiteCase(
    id: 'bbc',
    group: 'en',
    indexPages: const [
      'https://www.bbc.com/news',
      'https://www.bbc.co.uk/news',
      'https://www.bbc.co.uk/sport',
    ],
    articlePattern: RegExp(
      r'^https://www\.bbc\.(com|co\.uk)/(news|sport/[a-z-]+)/articles/[a-z0-9]+$',
    ),
    articles: const [
      'https://www.bbc.com/news/articles/c32l4k2xdvrzo',
      'https://www.bbc.co.uk/sport/football/articles/c3n04gy12r91o',
    ],
    pattern: 'Next.js, data-component',
  ),
  SiteCase(
    id: 'cnn',
    group: 'en',
    indexPages: const [
      'https://edition.cnn.com/',
      'https://edition.cnn.com/world'
    ],
    articlePattern: RegExp(
      r'^https://edition\.cnn\.com/\d{4}/\d{2}/\d{2}/[a-z-]+/[a-z0-9-]+(/index\.html)?$',
    ),
  ),
  SiteCase(
    id: 'guardian',
    group: 'en',
    indexPages: const [
      'https://www.theguardian.com/international',
      'https://www.theguardian.com/world',
    ],
    articlePattern: RegExp(
      r'^https://www\.theguardian\.com/[a-z-]+(/[a-z-]+)?/\d{4}/[a-z]{3}/\d{2}/[a-z0-9-]+$',
    ),
    articles: const [
      'https://www.theguardian.com/info/2024/feb/28/what-is-the-deeply-read-list',
    ],
  ),
  SiteCase(
    id: 'aljazeera',
    group: 'en',
    indexPages: const [
      'https://www.aljazeera.com/',
      'https://www.aljazeera.com/news/'
    ],
    articlePattern: RegExp(
      r'^https://www\.aljazeera\.com/[a-z-]+/\d{4}/\d{1,2}/\d{1,2}/[a-z0-9-]+$',
    ),
  ),
  SiteCase(
    id: 'skysports',
    group: 'en',
    indexPages: const ['https://www.skysports.com/football/news'],
    articlePattern: RegExp(
        r'^https://www\.skysports\.com/[a-z-]+/news/\d+/\d+/[a-z0-9-]+$'),
  ),
  // ------------------------------------------- báo Việt khác (đa dạng CMS)
  SiteCase(
    id: 'kenh14',
    group: 'vi',
    indexPages: const ['https://kenh14.vn/'],
    articlePattern: RegExp(r'^https://kenh14\.vn/[a-z0-9-]+-\d{15,}\.chn$'),
  ),
  SiteCase(
    id: 'cafef',
    group: 'vi',
    indexPages: const ['https://cafef.vn/'],
    // Trang trả link m.cafef.vn cho trình duyệt di động.
    articlePattern:
        RegExp(r'^https://(m\.)?cafef\.vn/[a-z0-9-]+-\d{15,}\.chn$'),
  ),
  SiteCase(
    id: 'laodong',
    group: 'vi',
    indexPages: const ['https://laodong.vn/', 'https://laodong.vn/thoi-su/'],
    articlePattern:
        RegExp(r'^https://laodong\.vn/[a-z0-9-]+/[a-z0-9-]+-\d{6,}\.ldo$'),
  ),
  SiteCase(
    id: 'nld',
    group: 'vi',
    indexPages: const ['https://nld.com.vn/'],
    articlePattern: RegExp(r'^https://nld\.com\.vn/[a-z0-9-]+-\d{15,}\.htm$'),
  ),
  SiteCase(
    id: '24h',
    group: 'vi',
    indexPages: const ['https://www.24h.com.vn/'],
    articlePattern: RegExp(
      r'^https://www\.24h\.com\.vn/[a-z0-9-]+/[a-z0-9-]+-c\d+a\d+\.html$',
    ),
  ),
  SiteCase(
    id: 'vtv',
    group: 'vi',
    indexPages: const ['https://vtv.vn/'],
    articlePattern:
        RegExp(r'^https://vtv\.vn/([a-z0-9-]+/)?[a-z0-9-]+-\d{12,}\.htm$'),
  ),
  // ------------------------------------------- quốc tế khác, nhiều kiểu
  SiteCase(
    id: 'npr',
    group: 'en',
    indexPages: const ['https://www.npr.org/sections/news/'],
    articlePattern: RegExp(
      r'^https://www\.npr\.org/\d{4}/\d{2}/\d{2}/(g-)?[a-z0-9-]+/[a-z0-9-]+$',
    ),
  ),
  SiteCase(
    id: 'theverge',
    group: 'en',
    indexPages: const ['https://www.theverge.com/'],
    articlePattern:
        RegExp(r'^https://www\.theverge\.com/[a-z-]+/\d{6,}/[a-z0-9-]+$'),
    pattern: 'Next.js / WordPress VIP',
  ),
  SiteCase(
    id: 'arstechnica',
    group: 'en',
    indexPages: const ['https://arstechnica.com/'],
    articlePattern: RegExp(
      r'^https://arstechnica\.com/[a-z-]+/\d{4}/\d{2}/[a-z0-9-]+/$',
    ),
    pattern: 'WordPress',
  ),
  SiteCase(
    id: 'nytimes',
    group: 'en',
    indexPages: const ['https://www.nytimes.com/section/world'],
    articlePattern: RegExp(
      r'^https://www\.nytimes\.com/\d{4}/\d{2}/\d{2}/[a-z/-]+\.html$',
    ),
    pattern: 'tường phí',
  ),
  SiteCase(
    id: 'medium',
    group: 'en',
    indexPages: const ['https://medium.com/tag/programming'],
    articlePattern:
        RegExp(r'^https://medium\.com/[@a-z0-9.-]+/[a-z0-9-]+-[0-9a-f]{8,}$'),
    pattern: 'SPA (React), một phần sau tường đăng nhập',
  ),
  SiteCase(
    id: 'devto',
    group: 'en',
    indexPages: const ['https://dev.to/'],
    articlePattern:
        RegExp(r'^https://dev\.to/[a-z0-9_-]+/[a-z0-9-]+-[a-z0-9]{3,5}$'),
    pattern: 'blog kỹ thuật, khối mã',
  ),
  SiteCase(
    id: 'substack',
    group: 'en',
    indexPages: const ['https://www.noahpinion.blog/archive'],
    articlePattern: RegExp(r'^https://www\.noahpinion\.blog/p/[a-z0-9-]+$'),
    pattern: 'Substack',
  ),
  SiteCase(
    id: 'bbc_learning',
    group: 'en',
    indexPages: const ['https://www.bbc.co.uk/learningenglish/english/'],
    articlePattern: RegExp(
      r'^https://www\.bbc\.co\.uk/learningenglish/english/[a-z0-9-]+/[a-z0-9-]+(/[a-z0-9-]+)?$',
    ),
    pattern: 'học tiếng Anh',
  ),
  SiteCase(
    id: 'mdn',
    group: 'en',
    indexPages: const [],
    articlePattern: RegExp(r'$^'),
    articles: const [
      'https://developer.mozilla.org/en-US/docs/Web/HTML/Element/table',
    ],
    pattern: 'tài liệu kỹ thuật: bảng, khối mã',
  ),
  SiteCase(
    id: 'gutenberg',
    group: 'en',
    indexPages: const [],
    articlePattern: RegExp(r'$^'),
    articles: const ['https://www.gutenberg.org/files/1342/1342-h/1342-h.htm'],
    pattern: 'sách rất dài (giới hạn NFR-13)',
  ),
  SiteCase(
    id: 'arxiv_pdf',
    group: 'en',
    indexPages: const [],
    articlePattern: RegExp(r'$^'),
    articles: const ['https://arxiv.org/pdf/1706.03762'],
    pattern: 'PDF (YC-1.7)',
  ),
  // -------------------------------------------- các kiểu kỹ thuật khác
  SiteCase(
    id: 'wikipedia',
    group: 'en',
    indexPages: const [],
    articlePattern: RegExp(r'$^'),
    articles: const ['https://en.wikipedia.org/wiki/Remote_work'],
    pattern: 'section lồng nhau, nhiều chú thích',
  ),
  SiteCase(
    id: 'voa',
    group: 'en',
    indexPages: const ['https://learningenglish.voanews.com/'],
    articlePattern: RegExp(
        r'^https://learningenglish\.voanews\.com/a/[a-z0-9-]+/\d+\.html$'),
    pattern: 'bài học tiếng Anh, nguồn công cộng (YC-1.13)',
  ),
  SiteCase(
    id: 'http_redirect',
    group: 'en',
    indexPages: const [],
    articlePattern: RegExp(r'$^'),
    articles: const ['http://en.wikipedia.org/wiki/Web_scraping'],
    pattern: 'http → https chuyển hướng',
  ),
];
