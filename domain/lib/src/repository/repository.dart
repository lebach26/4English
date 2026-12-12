import '../../domain.dart';

abstract class Repository {
  bool get isLoggedIn;

  bool get isFirstLaunchApp;

  bool get isFirstLogin;

  bool get isDarkMode;

  LanguageCode get languageCode;

  Stream<bool> get onConnectivityChanged;

  Future<void> active(String username, String password);

  Future<void> login(String email, String password);

  Future<void> logout();

  Future<void> resetPassword({
    required String token,
    required String email,
    required String password,
    required String confirmPassword,
  });

  Future<void> forgotPassword(String email);

  Future<void> register({
    required String username,
    required String email,
    required String password,
    required Gender gender,
  });

  User getUserPreference();

  Future<void> clearCurrentUserData();

  Future<bool> saveDeviceToken(String deviceToken);

  Future<bool> saveIsFirstLogin(bool isFirstLogin);

  Future<bool> saveIsFirstLaunchApp(bool isFirstLaunchApp);

  Future<PagedList<User>> getUsers({
    required int page,
    required int? limit,
  });

  Future<bool> saveIsDarkMode(bool isDarkMode);

  Future<bool> saveLanguageCode(LanguageCode languageCode);

  Future<User> getMe();

  int putLocalUser(User user);

  Stream<List<User>> getLocalUsersStream();

  List<User> getLocalUsers();

  User? getLocalUser(int id);

  bool deleteImageUrl(int id);

  int deleteAllUsersAndImageUrls();

  // ----- Vocabulary (học từ vựng, offline) -----

  /// Nạp dữ liệu từ vựng mẫu từ asset vào DB local nếu DB đang rỗng.
  /// Trả về số từ đã seed (0 nếu đã có dữ liệu từ trước).
  Future<int> seedVocabulariesIfEmpty();

  /// Toàn bộ từ vựng trong DB local.
  List<Vocabulary> getVocabularies();

  /// Một trang từ vựng (sắp theo chữ cái), lọc theo chủ đề + tìm kiếm tiền tố.
  List<Vocabulary> getVocabulariesPaged({
    required int offset,
    required int limit,
    String? topic,
    String? search,
  });

  /// Stream toàn bộ từ vựng, phát lại mỗi khi dữ liệu đổi.
  Stream<List<Vocabulary>> getVocabulariesStream();

  /// Các từ đã đến hạn ôn tại thời điểm hiện tại.
  List<Vocabulary> getDueVocabularies();

  /// Lưu/cập nhật một từ, trả về id.
  int putVocabulary(Vocabulary vocabulary);

  /// Xoá toàn bộ từ vựng local.
  int deleteAllVocabularies();

  /// Tra một từ trong từ điển offline. Trả về null nếu không có.
  /// Chuẩn hoá chữ thường + bỏ dấu câu khi tra.
  Vocabulary? lookupWord(String word);
}
