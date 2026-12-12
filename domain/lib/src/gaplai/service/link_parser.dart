/// Kết quả phân tích một chuỗi người dùng dán hoặc chia sẻ.
sealed class LinkParseResult {
  const LinkParseResult();
}

/// Link trang web mở được.
class ValidLink extends LinkParseResult {
  const ValidLink({required this.url, required this.id, required this.domain});

  /// Link như người dùng đưa vào (đã thêm https:// nếu thiếu).
  final String url;

  /// Link đã chuẩn hóa — khóa chống trùng trong lịch sử (YC-10.4).
  final String id;

  /// Tên miền không có "www.".
  final String domain;
}

/// Không phải link (YC-1.3).
class InvalidLink extends LinkParseResult {
  const InvalidLink();
}

/// Link tới nội dung không phải trang web (YC-1.7).
class UnsupportedLink extends LinkParseResult {
  const UnsupportedLink(this.kind);

  /// "PDF", "video", "ảnh"… — điền vào `linkErrorUnsupported`.
  final String kind;
}

/// Phân tích link — requirements YC-1.2, YC-1.3, YC-1.7, YC-10.4.
class LinkParser {
  const LinkParser();

  static final RegExp _urlInText = RegExp(
    r'''(https?://[^\s<>"']+|www\.[^\s<>"']+)''',
    caseSensitive: false,
  );

  static const Map<String, String> _unsupported = {
    'pdf': 'PDF',
    'epub': 'EPUB',
    'mp4': 'video',
    'mov': 'video',
    'webm': 'video',
    'm3u8': 'video',
    'mp3': 'âm thanh',
    'm4a': 'âm thanh',
    'jpg': 'ảnh',
    'jpeg': 'ảnh',
    'png': 'ảnh',
    'gif': 'ảnh',
    'webp': 'ảnh',
  };

  /// Lấy link đầu tiên trong một đoạn chữ được chia sẻ (YC-1.2).
  String? firstLinkIn(String text) {
    final match = _urlInText.firstMatch(text);
    if (match == null) {
      return null;
    }

    // Bỏ dấu câu dính ở cuối link trong câu văn: "…xem https://a.vn/b."
    return match.group(0)!.replaceAll(RegExp(r'[).,;:!?\]]+$'), '');
  }

  LinkParseResult parse(String input) {
    var text = input.trim();
    if (text.isEmpty) {
      return const InvalidLink();
    }

    // Đoạn chữ có link ở giữa: lấy link đầu tiên.
    if (text.contains(RegExp(r'\s'))) {
      final found = firstLinkIn(text);
      if (found == null) {
        return const InvalidLink();
      }
      text = found;
    }

    if (text.toLowerCase().startsWith('www.')) {
      text = 'https://$text';
    }

    final uri = Uri.tryParse(text);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        !uri.host.contains('.') ||
        uri.host.startsWith('.') ||
        uri.host.endsWith('.')) {
      return const InvalidLink();
    }

    final lastSegment =
        uri.pathSegments.isEmpty ? '' : uri.pathSegments.last.toLowerCase();
    final dot = lastSegment.lastIndexOf('.');
    if (dot > 0) {
      final kind = _unsupported[lastSegment.substring(dot + 1)];
      if (kind != null) {
        return UnsupportedLink(kind);
      }
    }

    return ValidLink(
      url: uri.toString(),
      id: normalize(uri),
      domain: domainOf(uri),
    );
  }

  /// Tên miền hiển thị: bỏ "www." và "m.".
  String domainOf(Uri uri) {
    final host = uri.host.toLowerCase();
    if (host.startsWith('www.')) {
      return host.substring(4);
    }
    if (host.startsWith('m.')) {
      return host.substring(2);
    }

    return host;
  }

  /// Hai link là cùng một bài khi giống nhau sau khi bỏ tham số theo dõi
  /// (`utm_*`, `fbclid`, `gclid`…), mảnh `#`, "www." và dấu "/" cuối (YC-10.4).
  String normalize(Uri uri) {
    const tracking = {
      'fbclid',
      'gclid',
      'dclid',
      'msclkid',
      'mc_cid',
      'mc_eid',
      'igshid',
      'ref_src',
    };
    final params = Map.of(uri.queryParameters)
      ..removeWhere(
        (key, _) =>
            key.toLowerCase().startsWith('utm_') ||
            tracking.contains(key.toLowerCase()),
      );
    final sortedKeys = params.keys.toList()..sort();
    final query = sortedKeys.map((k) => '$k=${params[k]}').join('&');
    var path = uri.path;
    while (path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }

    return '${domainOf(uri)}$path${query.isEmpty ? '' : '?$query'}';
  }
}
