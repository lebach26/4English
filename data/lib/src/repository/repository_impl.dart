import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dartx/dartx.dart';
import 'package:domain/domain.dart';
import 'package:injectable/injectable.dart';

import '../../data.dart';

@LazySingleton(as: Repository)
class RepositoryImpl implements Repository {
  RepositoryImpl(
    this._appApiService,
    this._appPreferences,
    this._appDatabase,
    this._preferenceUserDataMapper,
    this._userDataMapper,
    this._languageCodeDataMapper,
    this._genderDataMapper,
    this._localUserDataMapper,
    this._localVocabularyDataMapper,
    this._vocabularyAssetDataSource,
  );

  final AppApiService _appApiService;
  final AppPreferences _appPreferences;
  final AppDatabase _appDatabase;
  final PreferenceUserDataMapper _preferenceUserDataMapper;
  final UserDataMapper _userDataMapper;
  final LanguageCodeDataMapper _languageCodeDataMapper;
  final GenderDataMapper _genderDataMapper;
  final LocalUserDataMapper _localUserDataMapper;
  final LocalVocabularyDataMapper _localVocabularyDataMapper;
  final VocabularyAssetDataSource _vocabularyAssetDataSource;

  @override
  bool get isLoggedIn => _appPreferences.isLoggedIn;

  @override
  bool get isFirstLogin => _appPreferences.isFirstLogin;

  @override
  bool get isFirstLaunchApp => _appPreferences.isFirstLaunchApp;

  @override
  Stream<bool> get onConnectivityChanged => Connectivity()
      .onConnectivityChanged
      .map((event) => event != ConnectivityResult.none);

  @override
  bool get isDarkMode => _appPreferences.isDarkMode;

  @override
  LanguageCode get languageCode =>
      _languageCodeDataMapper.mapToEntity(_appPreferences.languageCode);

  @override
  Future<bool> saveIsFirstLogin(bool isFirstLogin) {
    return _appPreferences.saveIsFirstLogin(isFirstLogin);
  }

  @override
  Future<bool> saveIsFirstLaunchApp(bool isFirstLaunchApp) {
    return _appPreferences.saveIsFirsLaunchApp(isFirstLaunchApp);
  }

  @override
  Future<void> login(String email, String password) async {
    final response = await _appApiService.login(email, password);
    await _saveTokenAndUser(response.data);
  }

  @override
  Future<void> logout() async {
    await _appApiService.logout();
    await _appPreferences.clearCurrentUserData();
  }

  @override
  Future<void> resetPassword({
    required String token,
    required String email,
    required String password,
    required String confirmPassword,
  }) =>
      _appApiService.resetPassword(
        token: token,
        email: email,
        password: password,
      );

  @override
  Future<void> forgotPassword(String email) =>
      _appApiService.forgotPassword(email);

  @override
  Future<void> register({
    required String username,
    required String email,
    required String password,
    required Gender gender,
  }) async {
    final response = await _appApiService.register(
      username: username,
      email: email,
      password: password,
      gender: _genderDataMapper.mapToData(gender),
    );
    await _saveTokenAndUser(response.data);
  }

  @override
  User getUserPreference() =>
      _preferenceUserDataMapper.mapToEntity(_appPreferences.currentUser);

  @override
  Future<void> clearCurrentUserData() => _appPreferences.clearCurrentUserData();

  @override
  Future<bool> saveDeviceToken(String deviceToken) =>
      _appPreferences.saveDeviceToken(deviceToken);

  @override
  Future<PagedList<User>> getUsers({
    required int page,
    required int? limit,
  }) async {
    final response = await _appApiService.getUsers(page: page, limit: limit);

    return PagedList(data: _userDataMapper.mapToListEntity(response.results));
  }

  @override
  Future<bool> saveLanguageCode(LanguageCode languageCode) {
    return _appPreferences
        .saveLanguageCode(_languageCodeDataMapper.mapToData(languageCode));
  }

  @override
  Future<bool> saveIsDarkMode(bool isDarkMode) =>
      _appPreferences.saveIsDarkMode(isDarkMode);

  @override
  Future<User> getMe() async {
    final response = await _appApiService.getMe();

    return _userDataMapper.mapToEntity(response.data);
  }

  @override
  int deleteAllUsersAndImageUrls() {
    return _appDatabase.deleteAllUsersAndImageUrls();
  }

  @override
  bool deleteImageUrl(int id) {
    return _appDatabase.deleteImageUrl(id);
  }

  @override
  User? getLocalUser(int id) {
    return _localUserDataMapper.mapToEntity(_appDatabase.getUser(id));
  }

  @override
  List<User> getLocalUsers() {
    return _localUserDataMapper.mapToListEntity(_appDatabase.getUsers());
  }

  @override
  Stream<List<User>> getLocalUsersStream() {
    return _appDatabase
        .getUsersStream()
        .map((event) => _localUserDataMapper.mapToListEntity(event));
  }

  @override
  int putLocalUser(User user) {
    final userData = _localUserDataMapper.mapToData(user);

    return _appDatabase.putUser(userData);
  }

  Future<List<Object>> _saveTokenAndUser(AuthResponseData? authData) async {
    return Future.wait([
      _appPreferences.saveCurrentUser(PreferenceUserData(
        id: authData?.id ?? -1,
        email: authData?.email ?? '',
      )),
      if (authData != null && !authData.accessToken.isNullOrEmpty)
        _appPreferences.saveAccessToken(authData.accessToken!),
    ]);
  }

  @override
  Future<void> active(String username, String password) async {
    final response = await _appApiService.active(username, password);
    await _saveTokenAndUser(response.data);
  }

  // ----- Vocabulary -----

  @override
  Future<int> seedVocabulariesIfEmpty() async {
    final current = _appDatabase.vocabularyCount;
    final expected = await _vocabularyAssetDataSource.countSeedVocabularies();

    // Đã khớp số lượng với DB nguồn -> giữ nguyên (bảo toàn tiến độ học).
    if (current == expected && current > 0) {
      return 0;
    }

    // Lệch (lần đầu rỗng, hoặc bộ từ trong app đã cập nhật) -> nạp lại từ đầu.
    _appDatabase.deleteAllVocabularies();
    final seed = await _vocabularyAssetDataSource.loadSeedVocabularies();
    final ids = _appDatabase.putVocabularies(seed);

    return ids.length;
  }

  @override
  List<Vocabulary> getVocabularies() {
    return _localVocabularyDataMapper
        .mapToListEntity(_appDatabase.getVocabularies());
  }

  @override
  List<Vocabulary> getVocabulariesPaged({
    required int offset,
    required int limit,
    String? topic,
    String? search,
  }) {
    return _localVocabularyDataMapper.mapToListEntity(
      _appDatabase.getVocabulariesPaged(
        offset: offset,
        limit: limit,
        topic: topic,
        search: search,
      ),
    );
  }

  @override
  Stream<List<Vocabulary>> getVocabulariesStream() {
    return _appDatabase
        .getVocabulariesStream()
        .map((event) => _localVocabularyDataMapper.mapToListEntity(event));
  }

  @override
  List<Vocabulary> getDueVocabularies() {
    final now = DateTime.now().millisecondsSinceEpoch;

    return _localVocabularyDataMapper
        .mapToListEntity(_appDatabase.getDueVocabularies(now));
  }

  @override
  int putVocabulary(Vocabulary vocabulary) {
    final data = _localVocabularyDataMapper.mapToData(vocabulary);

    return _appDatabase.putVocabulary(data);
  }

  @override
  int deleteAllVocabularies() {
    return _appDatabase.deleteAllVocabularies();
  }

  @override
  Vocabulary? lookupWord(String word) {
    // Chuẩn hoá: bỏ khoảng trắng + dấu câu quanh từ, hạ chữ thường.
    final cleaned = word
        .toLowerCase()
        .replaceAll(RegExp(r'''^[^a-z]+|[^a-z]+$'''), '')
        .trim();
    if (cleaned.isEmpty) return null;

    // Thử tra trực tiếp, rồi vài dạng gốc đơn giản (bỏ hậu tố thường gặp).
    for (final candidate in _lookupCandidates(cleaned)) {
      final data = _appDatabase.findVocabularyByWord(candidate);
      if (data != null) {
        return _localVocabularyDataMapper.mapToEntity(data);
      }
    }
    return null;
  }

  /// Dạng bất quy tắc hay gặp (V2/V3 -> V1, so sánh, số nhiều) để quy về gốc.
  static const Map<String, String> _irregularToBase = {
    // to be / to have / to do (chia ngôi, cực phổ biến)
    'is': 'be', 'are': 'be', 'am': 'be', 'was': 'be', 'were': 'be',
    'been': 'be', 'being': 'be',
    'has': 'have', 'having': 'have',
    'does': 'do', 'doing': 'do',
    // động từ bất quy tắc (quá khứ / quá khứ phân từ -> nguyên thể)
    'went': 'go', 'gone': 'go', 'going': 'go', 'did': 'do', 'done': 'do',
    'had': 'have', 'said': 'say', 'made': 'make', 'came': 'come',
    'took': 'take', 'taken': 'take', 'got': 'get', 'gotten': 'get',
    'saw': 'see', 'seen': 'see', 'knew': 'know', 'known': 'know',
    'gave': 'give', 'given': 'give', 'found': 'find', 'thought': 'think',
    'told': 'tell', 'became': 'become', 'left': 'leave', 'felt': 'feel',
    'brought': 'bring', 'began': 'begin', 'begun': 'begin', 'kept': 'keep',
    'held': 'hold', 'wrote': 'write', 'written': 'write', 'stood': 'stand',
    'heard': 'hear', 'let': 'let', 'meant': 'mean', 'met': 'meet',
    'paid': 'pay', 'put': 'put', 'ran': 'run', 'sat': 'sit',
    'spoke': 'speak', 'spoken': 'speak', 'spent': 'spend', 'understood':
        'understand', 'won': 'win', 'bought': 'buy', 'caught': 'catch',
    'taught': 'teach', 'built': 'build', 'sent': 'send', 'lost': 'lose',
    'drove': 'drive', 'driven': 'drive', 'ate': 'eat', 'eaten': 'eat',
    'fell': 'fall', 'fallen': 'fall', 'flew': 'fly', 'flown': 'fly',
    'drank': 'drink', 'drunk': 'drink', 'grew': 'grow', 'grown': 'grow',
    'threw': 'throw', 'thrown': 'throw', 'chose': 'choose', 'chosen': 'choose',
    'broke': 'break', 'broken': 'break', 'wore': 'wear', 'worn': 'wear',
    'woke': 'wake', 'woken': 'wake', 'rose': 'rise', 'risen': 'rise',
    'sold': 'sell', 'read': 'read', 'cut': 'cut', 'hit': 'hit',
    'cost': 'cost', 'set': 'set', 'shut': 'shut', 'hurt': 'hurt',
    // so sánh bất quy tắc
    'better': 'good', 'best': 'good', 'worse': 'bad', 'worst': 'bad',
    'more': 'much', 'most': 'much', 'less': 'little', 'least': 'little',
    'further': 'far', 'furthest': 'far', 'farther': 'far', 'farthest': 'far',
    // số nhiều bất quy tắc
    'children': 'child', 'men': 'man', 'women': 'woman', 'feet': 'foot',
    'teeth': 'tooth', 'geese': 'goose', 'mice': 'mouse', 'people': 'person',
    'lives': 'life', 'leaves': 'leaf', 'knives': 'knife', 'wives': 'wife',
    'wolves': 'wolf', 'shelves': 'shelf', 'thieves': 'thief',
  };

  /// Sinh các biến thể gốc để tăng khả năng tra trúng từ đã biến đổi
  /// (số nhiều, chia thì, so sánh). Thứ tự = độ ưu tiên.
  List<String> _lookupCandidates(String w) {
    final out = <String>[w];

    // 1. Bất quy tắc (ưu tiên cao, chắc chắn đúng).
    final irr = _irregularToBase[w];
    if (irr != null) out.add(irr);

    // 2. Số nhiều / ngôi thứ 3 "-ies" -> "-y" (studies -> study)
    if (w.endsWith('ies') && w.length > 4) {
      out.add('${w.substring(0, w.length - 3)}y');
    }
    // 3. "-es" -> bỏ "es" (boxes -> box, goes -> go)
    if (w.endsWith('es') && w.length > 3) {
      out.add(w.substring(0, w.length - 2));
    }
    // 4. "-s" -> bỏ "s" (books -> book)
    if (w.endsWith('s') && w.length > 3) {
      out.add(w.substring(0, w.length - 1));
    }
    // 5. "-ing"
    if (w.endsWith('ing') && w.length > 5) {
      final stem = w.substring(0, w.length - 3);
      out.add(stem); // playing -> play
      out.add('${stem}e'); // making -> make
      if (stem.length >= 2 && stem[stem.length - 1] == stem[stem.length - 2]) {
        out.add(stem.substring(0, stem.length - 1)); // running -> run
      }
    }
    // 6a. "-ied" -> "-y" (carried -> carry, studied -> study, tried -> try)
    if (w.endsWith('ied') && w.length > 4) {
      out.add('${w.substring(0, w.length - 3)}y');
    }
    // 6b. "-ed"
    if (w.endsWith('ed') && w.length > 4) {
      final stem = w.substring(0, w.length - 2);
      out.add(stem); // walked -> walk
      out.add('${stem}e'); // liked -> like
      if (stem.length >= 2 && stem[stem.length - 1] == stem[stem.length - 2]) {
        out.add(stem.substring(0, stem.length - 1)); // stopped -> stop
      }
    }
    // 7. "-er"/"-est" so sánh (bigger -> big, happiest -> happy)
    if (w.endsWith('er') && w.length > 4) {
      out.add(w.substring(0, w.length - 2));
    }
    if (w.endsWith('est') && w.length > 4) {
      final stem = w.substring(0, w.length - 3);
      out.add(stem);
      out.add('${stem}y'); // happiest -> happy (sau khi i->y xử lý riêng)
      if (stem.length >= 2 && stem[stem.length - 1] == stem[stem.length - 2]) {
        out.add(stem.substring(0, stem.length - 1)); // biggest -> big
      }
    }
    if (w.endsWith('ier') && w.length > 4) {
      out.add('${w.substring(0, w.length - 3)}y'); // happier -> happy
    }
    if (w.endsWith('iest') && w.length > 5) {
      out.add('${w.substring(0, w.length - 4)}y');
    }

    // loại trùng, giữ thứ tự
    final seen = <String>{};
    return out.where((e) => e.isNotEmpty && seen.add(e)).toList();
  }
}
