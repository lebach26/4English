// Nội dung bài ở chế độ đọc — requirements YC-1.5, YC-1.5a, YC-1.9, YC-1.10.
//
// Phần chữ tra được nằm ở `Article.paragraphs` (mỗi phần tử là một đơn vị
// chữ: đoạn, tiêu đề phụ, mục danh sách, trích dẫn, ô bảng). Danh sách
// [ContentBlock] chỉ nói cách xếp các đơn vị đó lên màn hình và giữ các khối
// không tra được (mã, ảnh, nội dung nhúng). Nhờ vậy tô từ, tách câu, vị trí
// đọc và khối Xong bài vẫn chạy trên cùng một danh sách chữ như bài mẫu.

/// Loại khối nội dung (YC-1.5a).
enum ContentBlockKind {
  paragraph,
  heading,
  listItem,
  quote,
  code,
  table,
  image,
  embed,
}

/// Nội dung nhúng không hiển thị ở chế độ đọc (YC-1.5a, dòng cuối).
enum EmbedKind { video, embed, form }

/// Một khối của bài ở chế độ đọc.
class ContentBlock {
  const ContentBlock._({
    required this.kind,
    this.paragraph = -1,
    this.level = 0,
    this.ordinal,
    this.rows = const [],
    this.code = '',
    this.src,
    this.caption = '',
    this.width,
    this.height,
    this.embedKind = EmbedKind.embed,
  });

  /// Khối chữ tra được: [paragraph] là chỉ số trong `Article.paragraphs`.
  const ContentBlock.text(
    ContentBlockKind kind,
    int paragraph, {
    int level = 0,
    int? ordinal,
  }) : this._(
          kind: kind,
          paragraph: paragraph,
          level: level,
          ordinal: ordinal,
        );

  /// Bảng: mỗi ô là chỉ số trong `Article.paragraphs`, `-1` khi ô trống.
  const ContentBlock.table(List<List<int>> rows)
      : this._(kind: ContentBlockKind.table, rows: rows);

  /// Khối mã: không tra, không tô, không tách câu.
  const ContentBlock.code(String code)
      : this._(kind: ContentBlockKind.code, code: code);

  /// Ảnh: link tuyệt đối http(s); không lưu tạm ảnh (YC-1.10).
  const ContentBlock.image(
    String src, {
    String caption = '',
    int? width,
    int? height,
  }) : this._(
          kind: ContentBlockKind.image,
          src: src,
          caption: caption,
          width: width,
          height: height,
        );

  const ContentBlock.embed(EmbedKind kind)
      : this._(kind: ContentBlockKind.embed, embedKind: kind);

  final ContentBlockKind kind;

  /// Chỉ số đơn vị chữ, `-1` với khối không có chữ tra được.
  final int paragraph;

  /// Tiêu đề phụ: 2–6 (h2–h6). Mục danh sách: độ sâu lồng, từ 0.
  final int level;

  /// Số thứ tự của mục trong danh sách có đánh số; `null` là gạch đầu dòng.
  final int? ordinal;
  final List<List<int>> rows;
  final String code;
  final String? src;
  final String caption;

  /// Kích thước khai báo trong trang, để giữ chỗ đúng tỉ lệ (không xô bố cục).
  final int? width;
  final int? height;
  final EmbedKind embedKind;

  bool get isText => paragraph >= 0 && kind != ContentBlockKind.table;

  /// Tỉ lệ khung ảnh; mặc định 16:9 khi trang không khai báo.
  double get aspectRatio {
    final w = width;
    final h = height;
    if (w != null && h != null && w > 0 && h > 0) {
      return (w / h).clamp(0.3, 4.0);
    }

    return 16 / 9;
  }
}

/// Một liên kết trong đơn vị chữ [paragraph], khoảng ký tự [start]–[end].
class TextLink {
  const TextLink({
    required this.paragraph,
    required this.start,
    required this.end,
    required this.href,
  });

  final int paragraph;
  final int start;
  final int end;

  /// Link tuyệt đối http(s).
  final String href;

  bool covers(int paragraph, int start, int end) =>
      paragraph == this.paragraph && start < this.end && end > this.start;
}

/// Kết quả tách nội dung chính của một trang (YC-1.5).
class ExtractedArticle {
  const ExtractedArticle({
    required this.title,
    required this.paragraphs,
    required this.blocks,
    this.links = const [],
    this.siteName,
    this.canonicalUrl,
  });

  final String title;
  final List<String> paragraphs;
  final List<ContentBlock> blocks;
  final List<TextLink> links;

  /// Tên nguồn trang khai báo (`og:site_name`), nếu có.
  final String? siteName;

  /// Link chuẩn trang khai báo (YC-10.4, 0.4).
  final String? canonicalUrl;
}

/// Kết quả tải và tách một trang.
sealed class ContentFetchResult {
  const ContentFetchResult();
}

/// Tách được: hiển thị ở chế độ đọc.
class ContentExtracted extends ContentFetchResult {
  const ContentExtracted(this.article);

  final ExtractedArticle article;
}

/// Vì sao không mở được ở chế độ đọc — để chẩn đoán và kiểm thử; người dùng
/// luôn được chuyển sang trang gốc (YC-1.6), nơi trang tự nói điều nó muốn.
enum NotReadableReason {
  /// Không tìm được nội dung chính, hoặc nội dung quá ngắn.
  noArticle,

  /// Trang chủ, trang chuyên mục, trang danh sách bài.
  indexPage,

  /// Bài quá dài cho màn đọc (NFR-13).
  tooLong,

  /// Trang lớn hơn giới hạn tải.
  tooLarge,

  /// 401, 403, hoặc trang thử thách chống bot ("Just a moment…").
  accessDenied,

  /// 429.
  rateLimited,

  /// Mã lỗi HTTP khác (404, 5xx…).
  httpError,

  /// Chứng chỉ, bắt tay TLS lỗi.
  insecure,

  /// Kết nối không được hoặc hết giờ trong khi máy vẫn có thể có mạng.
  unreachable,
}

/// Tải được nhưng không tách được, hoặc bộ tải của ứng dụng không lấy được
/// trang: chuyển sang trang gốc (YC-1.6). WebView dùng ngăn mạng của hệ điều
/// hành và chạy JavaScript, nên thường mở được trang mà bộ tải không lấy được.
class ContentNotReadable extends ContentFetchResult {
  const ContentNotReadable([
    this.reason = NotReadableReason.noArticle,
    this.statusCode,
  ]);

  final NotReadableReason reason;
  final int? statusCode;
}

/// Không phải trang web (YC-1.7). [kind]: "PDF", "video", "ảnh"…
class ContentUnsupported extends ContentFetchResult {
  const ContentUnsupported(this.kind);

  final String kind;
}

/// Không tải được và nên coi là lỗi mạng. Chỗ gọi kiểm tra trạng thái mạng
/// của máy: mất mạng thì báo; còn mạng thì thử trang gốc.
class ContentLoadFailed extends ContentFetchResult {
  const ContentLoadFailed({this.isTimeout = false});

  /// Hết giờ (kết nối hoặc tải) thay vì bị từ chối hay không phân giải được.
  final bool isTimeout;
}

/// Lỗi mở trang hiển thị cho người dùng ở EN-01.
enum OpenFailure {
  /// Máy mất mạng (`linkErrorOffline`).
  offline,

  /// Có mạng nhưng trang không phản hồi, từ chối hoặc lỗi.
  unreachable,

  /// Kết nối không an toàn: chứng chỉ không hợp lệ, hoặc mạng đang can thiệp
  /// vào kết nối (proxy giải mã TLS, bộ lọc nội dung).
  insecure,
}
