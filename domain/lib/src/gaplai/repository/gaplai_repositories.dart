import '../entity/article_content.dart';
import '../entity/gaplai_entities.dart';

/// Gói từ điển trên máy không mở/đọc được (tệp hỏng, thiếu, bị khóa…). Tra
/// từ không dùng mạng, nên không có "lỗi mạng" ở đây.
class DictionaryUnavailableException implements Exception {
  const DictionaryUnavailableException([this.cause]);

  final Object? cause;

  @override
  String toString() => 'DictionaryUnavailableException($cause)';
}

/// Gói từ điển trên máy (requirements §5.1). Hoạt động khi mất mạng (YC-2.6).
abstract class DictionaryRepository {
  /// Tra chữ người dùng chạm hoặc kéo chọn. Không bao giờ ném lỗi vì không có
  /// từ — trả [LookupResult.found] = false (YC-2.5).
  Future<LookupResult> lookup(String text);

  /// Kết quả đã có sẵn của [text] (tra trước đó, hoặc vừa tra sẵn lúc ngón
  /// tay chạm xuống) — đọc ĐỒNG BỘ để bảng tra hiện nghĩa ngay ở khung đầu
  /// tiên, không qua khung xương. `null` khi chưa có.
  LookupResult? peek(String text);

  /// Mở sẵn gói từ điển (gọi khi vào màn đọc).
  Future<void> warmUp();
}

/// Kết quả thao tác Lưu trong bảng tra.
enum SaveOutcome {
  /// Tạo mục mới.
  newItem,

  /// Thêm câu gốc vào mục đã có (YC-4.4).
  addedSentence,

  /// Đúng câu đó đã có — không tạo bản trùng (YC-4.5).
  alreadySaved,
}

/// Sổ từ, lịch Gặp lại và lịch sử chấm thẻ (requirements §5.3).
abstract class LearningRepository {
  /// Danh sách mục hiện tại.
  List<SavedItem> get items;

  /// Phát lại mỗi khi Sổ từ hoặc lịch Gặp lại đổi.
  Stream<List<SavedItem>> watchItems();

  SavedItem? itemById(String id);

  /// Mục có từ gốc [lemma] (không phân biệt hoa thường).
  SavedItem? itemByLemma(String lemma);

  /// Lưu một từ kèm câu gốc (YC-4.1, 4.2, 4.4, 4.5).
  Future<SaveOutcome> save({
    required DictionaryEntry entry,
    required String surface,
    required String sentence,
    required String sense,
    String? articleId,
    String? articleTitle,
    String? articleUrl,
  });

  /// Bỏ đúng câu vừa lưu từ bảng tra ("Đã lưu" chạm lần nữa, YC-4.6). Xóa cả
  /// mục nếu không còn câu nào.
  Future<void> unsave({required String lemma, required String sentence});

  Future<void> deleteItem(String itemId);

  Future<void> deleteSentence(String itemId, String sentenceId);

  Future<void> updateSentence(
    String itemId,
    String sentenceId,
    String sentence,
  );

  /// Đặt lại nguyên một mục — dùng cho Hoàn tác sau khi xóa (YC-8.5).
  Future<void> restoreItem(SavedItem item);

  /// Ghi lịch mới sau một lần chấm và thêm vào lịch sử chấm thẻ.
  Future<void> recordGrade({
    required String itemId,
    required ReviewSchedule next,
    required bool remembered,
    required CardType cardType,
    required DateTime at,
  });

  /// Hoàn tác lần chấm gần nhất của [itemId]: đưa lịch về [previous] và đánh
  /// dấu bản ghi chấm là đã hoàn tác (YC-5.13).
  Future<void> undoGrade({
    required String itemId,
    required ReviewSchedule previous,
  });

  List<ReviewLogEntry> get reviewLog;

  /// Ghi một lần tra, kể cả khi không lưu (YC-2.12). Chưa hiển thị ở Bản 0.
  Future<void> recordLookup({
    required String surface,
    required String lemma,
    required bool found,
    String? articleId,
  });

  /// Số lần tra đã ghi — chỉ để kiểm thử và cho hộp thoại xóa dữ liệu.
  int get lookupCount;
}

/// Lịch sử đọc và nội dung bài lưu tạm (requirements YC-1.8–1.10, YC-10).
abstract class ArticleRepository {
  List<Article> get articles;

  Stream<List<Article>> watchArticles();

  Article? byId(String id);

  /// Ghi bài vào lịch sử hoặc cập nhật lần đọc gần nhất (YC-10.1, YC-10.4).
  /// Gọi mỗi lần nội dung bài hiện: tăng [Article.openCount].
  Future<Article> open(Article article);

  /// Ghi phần chữ vừa tách của bài [article] (YC-1.9): tạo bản ghi nếu chưa
  /// có, giữ nguyên vị trí và tiến độ nếu đã có. KHÔNG tăng
  /// [Article.openCount] — màn đọc gọi [open] khi nội dung thật sự hiện.
  Future<Article> saveContent(Article article);

  /// Lưu vị trí đọc liên tục (YC-10.9). [position] và [farthest] trong 0–1.
  /// Trả về `true` khi chính lần cập nhật này chuyển bài sang "Đã đọc xong"
  /// (YC-10.3) — để gửi `article_finished` đúng một lần.
  Future<bool> updateProgress(
    String id, {
    required double position,
    required double farthest,
  });

  Future<void> setStatus(String id, ArticleStatus status);

  /// "Không đọc tiếp bài này" và Hoàn tác của nó (YC-8.9).
  Future<void> setHiddenFromContinue(String id, {required bool hidden});

  /// Xóa bài khỏi lịch sử. Mục đã lưu vẫn giữ (YC-10.8).
  Future<void> delete(String id);

  Future<void> deleteAll();

  /// Xóa hẳn lịch sử tra gắn với các bài đã xóa — gọi khi hết giờ Hoàn tác
  /// (YC-2.12, HS-01).
  Future<void> purgeLookups(Set<String> articleIds);

  /// Đặt lại các bài đã xóa — Hoàn tác (YC-8.5, YC-10.8).
  Future<void> restore(List<Article> articles);

  /// Bài cho thẻ Đọc tiếp (YC-8.9): đang đọc, đọc gần nhất trong 7 ngày, chưa
  /// bị bỏ khỏi thẻ.
  Article? continueCandidate(DateTime now);
}

/// Tải một trang và tách nội dung chính để đọc ở chế độ đọc (YC-1.5–1.7).
///
/// Chỉ tải trang từ chính máy chủ của bài; nội dung bài KHÔNG được gửi đi
/// đâu khác (YC-1.10).
abstract class ArticleContentRepository {
  Future<ContentFetchResult> fetch(String url);

  /// Tách nội dung từ HTML của trang ĐANG HIỂN THỊ trong WebView của người
  /// dùng (chế độ đọc từ trang gốc, giống chế độ đọc của trình duyệt). Không
  /// tải gì thêm. Trang vẫn đang là trang chặn/thử thách →
  /// [ContentNotReadable] với lý do `accessDenied`.
  Future<ContentFetchResult> extractFromHtml(String html, String url);
}

/// Cài đặt, đồng ý và các cờ một lần.
abstract class SettingsRepository {
  AppSettings get current;

  Stream<AppSettings> watch();

  Future<void> update(AppSettings Function(AppSettings current) change);

  /// Ghi nhận một lần mở ứng dụng, để biết người dùng có vắng từ 3 ngày không.
  Future<void> recordAppOpen(DateTime now);
}

/// Trạng thái mạng — để báo "Không có mạng" ngay tại ô dán link (YC-1.3,
/// LinkInput) thay vì đợi trang tải lỗi.
abstract class ConnectivityRepository {
  Future<bool> isOnline();

  /// Phát mỗi khi trạng thái mạng đổi — viên "Ngoại tuyến" ở Hôm nay.
  Stream<bool> watchOnline();

  /// Đang dùng Wi-Fi (hoặc mạng dây) — để tự tải bộ dịch câu không hỏi
  /// (YC-3.3). Dữ liệu di động → `false`.
  Future<bool> isOnUnmeteredNetwork();
}

/// Lỗi khi dịch câu (YC-3.4, YC-3.5).
enum TranslationFailure {
  /// Chưa có bộ dịch trên máy và đang mất mạng.
  offlineNoModel,

  /// Chưa có bộ dịch trên máy, máy còn mạng: cần tải (tự tải khi Wi-Fi, hỏi
  /// trước khi dùng dữ liệu di động — YC-3.3).
  modelMissing,

  /// Dịch lỗi vì lý do khác.
  failed,
}

/// Trạng thái bộ dịch câu trên máy (mô hình Anh–Việt của ML Kit).
enum TranslationModelState {
  /// Chưa kiểm tra.
  unknown,
  notDownloaded,
  downloading,
  ready,

  /// Tải lỗi (mất mạng giữa chừng, hết bộ nhớ…) — tải lại được.
  failed,
}

/// Quản lý bộ dịch câu trên máy (YC-3.3, YC-3.8).
abstract class TranslationModelRepository {
  TranslationModelState get state;

  Stream<TranslationModelState> watch();

  /// Kiểm tra lại mô hình đã có trên máy chưa.
  Future<TranslationModelState> refresh();

  /// Tải mô hình. [unmeteredOnly]: chỉ tải qua Wi-Fi. Nhiều lời gọi cùng lúc
  /// dùng chung một lần tải. Trả về trạng thái sau cùng.
  Future<TranslationModelState> download({required bool unmeteredOnly});

  /// Giải phóng bộ dịch đang nạp trong bộ nhớ (YC-3.8). Mô hình đã tải vẫn
  /// giữ trên máy.
  Future<void> release();
}

/// Kết quả dịch một câu.
class TranslationResult {
  const TranslationResult.success(String this.text) : failure = null;

  const TranslationResult.failure(TranslationFailure this.failure)
      : text = null;

  final String? text;
  final TranslationFailure? failure;

  bool get isSuccess => text != null;
}

/// Dịch câu trên máy (requirements YC-3, ML Kit). Không bao giờ gửi câu ra
/// khỏi máy (YC-3.6).
abstract class TranslationRepository {
  Future<TranslationResult> translate(String sentence);

  /// Bản dịch đã có của [sentence] — đọc đồng bộ để hiện ngay. `null` khi
  /// chưa dịch.
  String? peek(String sentence);
}

/// Động cơ dịch một đoạn chữ ngắn (Bản 0: ML Kit trên máy, YC-3.1). Lớp
/// [TranslationRepository] lo chuẩn hóa đầu vào, chia câu dài, cache, khử
/// trùng, hết giờ; động cơ chỉ dịch.
abstract class SentenceTranslationEngine {
  Future<TranslationResult> translate(String text);
}

/// Xóa toàn bộ dữ liệu trên máy (YC-6.5).
abstract class DataResetRepository {
  /// Xóa Sổ từ, lịch ôn, lịch sử đọc, lịch sử tra, bài lưu tạm; giữ lựa chọn
  /// đồng ý; tạo mã cài đặt mới; đưa bài mẫu trở lại.
  Future<void> wipeAll();
}
