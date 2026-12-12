import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:domain/domain.dart';
import 'package:path_provider/path_provider.dart';

import 'gaplai_json.dart';

/// Kho dữ liệu học tập trên máy của Gaplai — requirements §5.3, NFR-12.
///
/// Một tệp JSON trong vùng lưu trữ riêng của ứng dụng. Đủ cho Bản 0 (Sổ từ
/// 5.000 mục, Lịch sử 500 bài) và không cần sinh code như ObjectBox.
///
/// - Ghi nguyên tử: ghi tệp tạm rồi đổi tên, nên tắt ngang không làm hỏng dữ
///   liệu cũ.
/// - Ghi tuần tự qua một chuỗi Future, không chồng nhau.
/// - Tiến độ đọc ghi trễ tối đa [progressDebounce] (YC-10.9: mất không quá vài
///   giây đọc gần nhất).
class GaplaiLocalStore {
  GaplaiLocalStore._(this._file);

  static const String fileName = 'gaplai_store.json';
  static const int schemaVersion = 1;
  static const Duration progressDebounce = Duration(seconds: 2);

  /// Số bài giữ phần chữ lưu tạm tối đa (YC-1.10, đề xuất 50).
  static const int maxCachedArticles = 50;

  /// Số bài giữ trong lịch sử tối đa (YC-10.10, đề xuất 500).
  static const int maxHistory = 500;

  /// Giới hạn lịch sử tra giữ trên máy.
  static const int maxLookups = 5000;

  final File _file;

  final List<SavedItem> items = [];
  final List<Article> articles = [];
  final List<ReviewLogEntry> reviewLog = [];
  final List<Map<String, Object?>> lookups = [];

  final _itemsController = StreamController<List<SavedItem>>.broadcast();
  final _articlesController = StreamController<List<Article>>.broadcast();

  Future<void> _writeChain = Future.value();
  Timer? _debounce;

  Stream<List<SavedItem>> get itemsStream => _itemsController.stream;
  Stream<List<Article>> get articlesStream => _articlesController.stream;

  /// Mở kho ở thư mục tài liệu của ứng dụng.
  static Future<GaplaiLocalStore> open({DateTime? now}) async {
    final dir = await getApplicationDocumentsDirectory();

    return openAt(File('${dir.path}/$fileName'), now: now);
  }

  /// Mở kho ở một tệp cụ thể — dùng trong kiểm thử.
  static Future<GaplaiLocalStore> openAt(File file, {DateTime? now}) async {
    final store = GaplaiLocalStore._(file);
    await store._load(now ?? DateTime.now());

    return store;
  }

  Future<void> _load(DateTime now) async {
    if (await _file.exists()) {
      try {
        final decoded = jsonDecode(await _file.readAsString());
        if (decoded is Map) {
          final json = decoded.cast<String, Object?>();
          final articleMaps = (json['articles'] as List?)
                  ?.whereType<Map>()
                  .map((m) => m.cast<String, Object?>())
                  .toList() ??
              <Map<String, Object?>>[];
          final fromFiles = await _loadContent(articleMaps);
          json['articles'] = articleMaps;
          _read(json);
          var needsMigration = false;
          for (final a in articles) {
            if (a.isSample || !a.hasContent) {
              continue;
            }
            if (fromFiles.contains(a.id)) {
              _writtenContent[a.id] = a.paragraphs;
            } else {
              // Dữ liệu cũ còn phần chữ trong tệp chính: tách ra ngay.
              needsMigration = true;
            }
          }
          if (needsMigration) {
            await flush();
          }

          return;
        }
      } on FormatException {
        // Tệp hỏng: giữ lại một bản để chẩn đoán, rồi bắt đầu lại.
        await _file.copy('${_file.path}.corrupt');
      }
    }

    // Lần đầu: bài mẫu nằm sẵn ở thẻ Đọc tiếp (YC-7.4, YC-8.9).
    articles.add(SampleArticle.create(now));
    await flush();
  }

  void _read(Map<String, Object?> json) {
    List<Map<String, Object?>> list(String key) =>
        (json[key] as List?)
            ?.whereType<Map>()
            .map((m) => m.cast<String, Object?>())
            .toList() ??
        const [];

    items
      ..clear()
      ..addAll(list('items').map(GaplaiJson.itemFrom));
    articles
      ..clear()
      ..addAll(list('articles').map(GaplaiJson.articleFrom));
    reviewLog
      ..clear()
      ..addAll(list('reviewLog').map(GaplaiJson.logEntryFrom));
    lookups
      ..clear()
      ..addAll(list('lookups'));
  }

  /// Tệp chính KHÔNG chứa phần chữ của bài (trừ bài mẫu, vốn nhỏ): phần chữ
  /// nằm ở tệp riêng [_contentFile], để tệp chính — ghi lại mỗi lần lưu tiến
  /// độ đọc — luôn nhỏ.
  Map<String, Object?> _toJson() => {
        'version': schemaVersion,
        'items': items.map(GaplaiJson.item).toList(),
        'articles': [
          for (final a in articles)
            GaplaiJson.article(a.isSample ? a : a.withoutContent()),
        ],
        'reviewLog': reviewLog.map(GaplaiJson.logEntry).toList(),
        'lookups': lookups,
      };

  // -------------------------------------------------- phần chữ lưu tạm

  /// Thư mục chứa phần chữ lưu tạm của từng bài (YC-1.9, YC-1.10).
  Directory get _contentDir =>
      Directory('${_file.parent.path}/$contentDirName');

  static const String contentDirName = 'gaplai_content';

  /// Phần chữ đã ghi xuống tệp, theo id bài. So bằng `identical` với
  /// `Article.paragraphs`: phần chữ chỉ được thay bằng danh sách mới, nên khác
  /// đối tượng nghĩa là cần ghi lại.
  final Map<String, List<String>> _writtenContent = {};

  /// Tên tệp phần chữ của bài [id]: băm FNV-1a 64 bit (id là link, có thể dài
  /// và chứa ký tự không dùng được trong tên tệp). Tệp ghi lại id để kiểm.
  File _contentFile(String id) {
    var hash = BigInt.parse('cbf29ce484222325', radix: 16);
    final prime = BigInt.parse('100000001b3', radix: 16);
    final mask = (BigInt.one << 64) - BigInt.one;
    for (final unit in utf8.encode(id)) {
      hash = ((hash ^ BigInt.from(unit)) * prime) & mask;
    }

    return File(
      '${_contentDir.path}/${hash.toRadixString(16).padLeft(16, '0')}.json',
    );
  }

  /// Đọc phần chữ của các bài trong [articleMaps] từ tệp riêng; bỏ các tệp
  /// không còn bài nào trỏ tới (bài đã bị xóa, đã quá giới hạn 50 bài).
  /// Trả về id các bài đã đọc được phần chữ từ tệp riêng.
  Future<Set<String>> _loadContent(
    List<Map<String, Object?>> articleMaps,
  ) async {
    final referenced = <String>{};
    final loaded = <String>{};
    for (final map in articleMaps) {
      final id = map['id'];
      final inline = map['paragraphs'];
      if (id is! String || map['isSample'] == true) {
        continue;
      }
      if (inline is List && inline.isNotEmpty) {
        // Dữ liệu cũ còn phần chữ trong tệp chính: lần ghi sau sẽ chuyển ra
        // tệp riêng.
        continue;
      }
      final file = _contentFile(id);
      referenced.add(file.path);
      try {
        if (!await file.exists()) {
          continue;
        }
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is Map && decoded['id'] == id) {
          map
            ..['paragraphs'] = decoded['paragraphs']
            ..['blocks'] = decoded['blocks']
            ..['links'] = decoded['links'];
          loaded.add(id);
        }
      } on FormatException {
        // Tệp phần chữ hỏng: bài vẫn ở lịch sử, mở lại sẽ tải lại từ link.
      } on FileSystemException {
        // Như trên.
      }
    }

    try {
      if (await _contentDir.exists()) {
        // So theo tên tệp: dấu phân cách đường dẫn khác nhau giữa các nền.
        final names = referenced.map(_baseName).toSet();
        await for (final entity in _contentDir.list()) {
          if (entity is File && !names.contains(_baseName(entity.path))) {
            await entity.delete();
          }
        }
      }
    } on FileSystemException {
      // Dọn không được thì để lần sau.
    }

    return loaded;
  }

  static String _baseName(String path) => path.split(RegExp(r'[\\/]')).last;

  /// Các thao tác ghi, xóa tệp phần chữ cần làm ở lần ghi này.
  List<Future<void> Function()> _contentWrites() {
    final ops = <Future<void> Function()>[];
    final live = <String>{};
    for (final a in articles) {
      if (a.isSample || !a.hasContent) {
        continue;
      }
      live.add(a.id);
      final paragraphs = a.paragraphs;
      if (identical(_writtenContent[a.id], paragraphs)) {
        continue;
      }
      _writtenContent[a.id] = paragraphs;
      final full = GaplaiJson.article(a);
      final json = jsonEncode({
        'id': a.id,
        'paragraphs': full['paragraphs'],
        'blocks': full['blocks'],
        'links': full['links'],
      });
      final file = _contentFile(a.id);
      ops.add(() async {
        try {
          await file.parent.create(recursive: true);
          await _writeAtomic(file, json);
        } catch (_) {
          // Ghi lỗi: lần ghi sau thử lại.
          if (identical(_writtenContent[a.id], paragraphs)) {
            _writtenContent.remove(a.id);
          }
          rethrow;
        }
      });
    }
    for (final id in _writtenContent.keys.toList()) {
      if (!live.contains(id)) {
        _writtenContent.remove(id);
        final file = _contentFile(id);
        ops.add(() async {
          if (await file.exists()) {
            await file.delete();
          }
        });
      }
    }

    return ops;
  }

  /// Báo cho người nghe và ghi xuống tệp.
  Future<void> commit({bool items = false, bool articles = false}) {
    if (items) {
      _itemsController.add(List.unmodifiable(this.items));
    }
    if (articles) {
      _articlesController.add(List.unmodifiable(this.articles));
    }

    return flush();
  }

  /// Báo cho người nghe ngay, ghi xuống tệp sau [progressDebounce].
  void commitLater({bool articles = false}) {
    if (articles) {
      _articlesController.add(List.unmodifiable(this.articles));
    }
    _debounce?.cancel();
    _debounce = Timer(progressDebounce, flush);
  }

  /// Ghi ngay mọi thay đổi đang chờ.
  Future<void> flush() {
    _debounce?.cancel();
    _debounce = null;
    final content = jsonEncode(_toJson());
    final contentOps = _contentWrites();
    // Một lần ghi lỗi không được chặn các lần ghi sau: chuỗi luôn đi tiếp, lỗi
    // chỉ trả về cho chỗ gọi lần ghi đó. Phần chữ ghi trước tệp chính: tắt
    // ngang giữa chừng thì tệp chính cũ vẫn khớp, tệp phần chữ thừa được dọn
    // ở lần mở sau.
    final write = _writeChain.catchError((Object _) {}).then((_) async {
      for (final op in contentOps) {
        await op();
      }
      await _writeAtomic(_file, content);
    });
    _writeChain = write;

    return write;
  }

  /// Ghi nguyên tử: ghi tệp tạm rồi đổi tên. Đổi tên có thể bị từ chối tạm
  /// thời khi tệp đích đang bị tiến trình khác giữ (trình quét virus trên
  /// Windows, sao lưu): thử lại vài lần trước khi báo lỗi.
  static Future<void> _writeAtomic(File target, String content) async {
    final temp = File('${target.path}.tmp');
    await temp.writeAsString(content, flush: true);
    for (var attempt = 1;; attempt++) {
      try {
        await temp.rename(target.path);

        return;
      } on FileSystemException {
        if (attempt >= 8) {
          rethrow;
        }
        await Future<void>.delayed(
            Duration(milliseconds: 25 * attempt * attempt));
      }
    }
  }

  /// Giới hạn kích thước: bỏ phần chữ lưu tạm của bài cũ và bài quá hạn mức
  /// lịch sử (YC-1.10, YC-10.10).
  void enforceLimits() {
    articles.sort((a, b) => b.lastReadAt.compareTo(a.lastReadAt));
    if (articles.length > maxHistory) {
      articles.removeRange(maxHistory, articles.length);
    }
    var cached = 0;
    for (var i = 0; i < articles.length; i++) {
      final a = articles[i];
      if (a.paragraphs.isEmpty || a.isSample) {
        continue;
      }
      cached++;
      if (cached > maxCachedArticles) {
        articles[i] = a.withoutContent();
      }
    }
    if (lookups.length > maxLookups) {
      lookups.removeRange(0, lookups.length - maxLookups);
    }
  }

  /// Xóa toàn bộ dữ liệu học tập, đưa bài mẫu trở lại (YC-6.5).
  Future<void> wipe(DateTime now) {
    items.clear();
    articles
      ..clear()
      ..add(SampleArticle.create(now));
    reviewLog.clear();
    lookups.clear();

    return commit(items: true, articles: true);
  }

  static final Random _random = Random.secure();

  /// UUID v4 ngẫu nhiên — định danh duy nhất toàn cục cho bản ghi (§5.3) và
  /// mã cài đặt gửi làm `distinct_id` (events.json: install_id là UUID v4).
  static String newId() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // phiên bản 4
    bytes[8] = (bytes[8] & 0x3f) | 0x80; // biến thể RFC 4122
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
