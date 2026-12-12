import 'package:injectable/injectable.dart';

import '../../../../data.dart';
import 'generated/objectbox.g.dart';

@LazySingleton()
class AppDatabase {
  AppDatabase(this.store);

  final Store store;

  int putUser(LocalUserData user) {
    return store.box<LocalUserData>().put(user);
  }

  Stream<List<LocalUserData>> getUsersStream() {
    return store
        .box<LocalUserData>()
        .query()
        .watch(triggerImmediately: true)
        .map((query) => query.find());
  }

  List<LocalUserData> getUsers() {
    return store.box<LocalUserData>().getAll();
  }

  LocalUserData? getUser(int id) {
    return store.box<LocalUserData>().get(id);
  }

  bool deleteImageUrl(int id) {
    return store.box<LocalImageUrlData>().remove(id);
  }

  int deleteAllUsersAndImageUrls() {
    store.box<LocalImageUrlData>().removeAll();

    return store.box<LocalUserData>().removeAll();
  }

  // ----- Vocabulary -----

  int get vocabularyCount => store.box<LocalVocabularyData>().count();

  int putVocabulary(LocalVocabularyData vocabulary) {
    return store.box<LocalVocabularyData>().put(vocabulary);
  }

  List<int> putVocabularies(List<LocalVocabularyData> vocabularies) {
    return store.box<LocalVocabularyData>().putMany(vocabularies);
  }

  List<LocalVocabularyData> getVocabularies() {
    return store.box<LocalVocabularyData>().getAll();
  }

  /// Trang từ vựng (sắp theo word), có lọc chủ đề + tìm kiếm tiền tố.
  List<LocalVocabularyData> getVocabulariesPaged({
    required int offset,
    required int limit,
    String? topic,
    String? search,
  }) {
    final box = store.box<LocalVocabularyData>();
    Condition<LocalVocabularyData>? cond;
    if (topic != null && topic.isNotEmpty) {
      cond = LocalVocabularyData_.topic.equals(topic);
    }
    if (search != null && search.isNotEmpty) {
      final s = LocalVocabularyData_.word
          .startsWith(search, caseSensitive: false);
      cond = cond == null ? s : cond.and(s);
    }
    final qb = cond == null
        ? box.query()
        : box.query(cond);
    qb.order(LocalVocabularyData_.word);
    final query = qb.build()
      ..offset = offset
      ..limit = limit;
    try {
      return query.find();
    } finally {
      query.close();
    }
  }

  int get totalVocabularyCount => store.box<LocalVocabularyData>().count();

  Stream<List<LocalVocabularyData>> getVocabulariesStream() {
    return store
        .box<LocalVocabularyData>()
        .query()
        .watch(triggerImmediately: true)
        .map((query) => query.find());
  }

  List<LocalVocabularyData> getDueVocabularies(int nowMillis) {
    final box = store.box<LocalVocabularyData>();
    // Đến hạn = chưa học (dueDateMillis == 0 hoặc null) hoặc dueDateMillis <= now.
    final query = box
        .query(LocalVocabularyData_.dueDateMillis
            .lessOrEqual(nowMillis)
            .or(LocalVocabularyData_.dueDateMillis.isNull())
            .or(LocalVocabularyData_.dueDateMillis.equals(0)))
        .order(LocalVocabularyData_.dueDateMillis)
        .build();
    try {
      return query.find();
    } finally {
      query.close();
    }
  }

  int deleteAllVocabularies() {
    return store.box<LocalVocabularyData>().removeAll();
  }

  /// Tra 1 từ theo [word] (so khớp chính xác, không phân biệt hoa thường).
  LocalVocabularyData? findVocabularyByWord(String word) {
    final box = store.box<LocalVocabularyData>();
    final query = box
        .query(LocalVocabularyData_.word.equals(word, caseSensitive: false))
        .build();
    try {
      return query.findFirst();
    } finally {
      query.close();
    }
  }
}
