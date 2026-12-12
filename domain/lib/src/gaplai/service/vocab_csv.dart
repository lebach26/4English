import '../entity/gaplai_entities.dart';

/// Xuất Sổ từ ra CSV — requirements YC-6.10.
///
/// Mỗi dòng là một câu gốc: từ gốc hoặc cụm từ, từ như xuất hiện, nghĩa đã
/// chọn, câu gốc, tiêu đề bài, link bài, ngày lưu. UTF-8 có BOM để Excel hiện
/// đúng tiếng Việt. Mục chưa có câu gốc (lưu từ menu chọn chữ) vẫn có một dòng.
class VocabCsv {
  const VocabCsv();

  static const String bom = '\uFEFF';

  /// [headers] theo đúng thứ tự cột, lấy từ Bảng chữ (`csvCol*`).
  String build({
    required List<SavedItem> items,
    required List<String> headers,
    required String Function(DateTime) formatDate,
  }) {
    final buffer = StringBuffer(bom)..write(_row(headers));
    final sorted = List.of(items)
      ..sort((a, b) => a.lemma.toLowerCase().compareTo(b.lemma.toLowerCase()));

    for (final item in sorted) {
      final sentences = List.of(item.sentences)
        ..sort((a, b) => a.savedAt.compareTo(b.savedAt));
      if (sentences.isEmpty) {
        buffer.write(_row([
          item.lemma,
          item.lemma,
          '',
          '',
          '',
          '',
          formatDate(item.createdAt),
        ]));
        continue;
      }
      for (final s in sentences) {
        buffer.write(_row([
          item.lemma,
          s.surface,
          s.sense,
          s.sentence,
          s.articleTitle ?? '',
          s.articleUrl ?? '',
          formatDate(s.savedAt),
        ]));
      }
    }

    return buffer.toString();
  }

  String _row(List<String> cells) => '${cells.map(_escape).join(',')}\r\n';

  /// RFC 4180: bọc ngoặc kép khi có dấu phẩy, ngoặc kép hay xuống dòng.
  String _escape(String value) {
    final needsQuotes = value.contains(RegExp(r'[",\r\n]'));
    final escaped = value.replaceAll('"', '""');

    return needsQuotes ? '"$escaped"' : escaped;
  }
}
