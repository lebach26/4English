import 'package:domain/domain.dart';

import 'gaplai_format.dart';

/// Một dòng của danh sách có nhóm: tiêu đề nhóm hoặc một phần tử.
sealed class ListingRow<T> {
  const ListingRow();
}

class GroupRow<T> extends ListingRow<T> {
  const GroupRow(this.group);

  final TimeGroup group;
}

class ItemRow<T> extends ListingRow<T> {
  const ItemRow(this.value);

  final T value;
}

/// Lọc, sắp xếp và nhóm cho Sổ từ và Lịch sử.
class Listing {
  const Listing._();

  /// Sổ từ (YC-8.3): tìm theo từ; "Mới nhất" nhóm nhẹ theo thời điểm lưu
  /// (Hôm nay, Tuần này, Trước đó); "A–Z" không nhóm.
  static List<ListingRow<SavedItem>> vocab({
    required List<SavedItem> items,
    required VocabSort sort,
    required String query,
    required DateTime now,
  }) {
    final q = query.trim().toLowerCase();
    final matched = q.isEmpty
        ? List.of(items)
        : items.where((item) {
            if (item.lemma.toLowerCase().contains(q)) {
              return true;
            }
            // Tìm cả dạng như xuất hiện trong bài ("negotiated").
            return item.sentences.any((s) => s.surface.toLowerCase().contains(q));
          }).toList();

    if (sort == VocabSort.az) {
      matched.sort((a, b) => a.lemma.toLowerCase().compareTo(b.lemma.toLowerCase()));

      return [for (final item in matched) ItemRow(item)];
    }

    matched.sort((a, b) => b.lastSavedAt.compareTo(a.lastSavedAt));

    // Sổ từ dùng ba nhóm của YC-8.3: "Hôm qua" gộp vào "Tuần này".
    TimeGroup groupOf(SavedItem item) {
      final g = GaplaiFormat.groupOf(item.lastSavedAt, now);

      return g == TimeGroup.yesterday ? TimeGroup.thisWeek : g;
    }

    return _grouped(matched, groupOf);
  }

  /// Lịch sử (YC-10.5): theo thời điểm đọc gần nhất, lọc Tất cả / Đang đọc /
  /// Đã đọc xong, tìm theo tiêu đề hoặc tên nguồn, nhóm nhẹ theo thời gian.
  static List<ListingRow<Article>> history({
    required List<Article> articles,
    required ArticleStatus? status,
    required String query,
    required DateTime now,
  }) {
    final q = query.trim().toLowerCase();
    final matched = articles.where((a) {
      if (status != null && a.status != status) {
        return false;
      }
      if (q.isEmpty) {
        return true;
      }

      return a.title.toLowerCase().contains(q) ||
          a.domain.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) => b.lastReadAt.compareTo(a.lastReadAt));

    return _grouped(matched, (a) => GaplaiFormat.groupOf(a.lastReadAt, now));
  }

  static List<ListingRow<T>> _grouped<T>(
    List<T> sorted,
    TimeGroup Function(T) groupOf,
  ) {
    final rows = <ListingRow<T>>[];
    TimeGroup? current;
    for (final value in sorted) {
      final group = groupOf(value);
      if (group != current) {
        rows.add(GroupRow(group));
        current = group;
      }
      rows.add(ItemRow(value));
    }

    return rows;
  }
}
