import 'dart:convert';
import 'dart:io';

import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';
import 'package:intl/intl.dart';
import 'package:resources/resources.dart';
import 'package:share_plus/share_plus.dart';

import 'app_feedback.dart';
import 'gaplai_format.dart';

/// Xuất Sổ từ ra CSV qua bảng chia sẻ của hệ điều hành — requirements YC-6.10.
///
/// Mọi bước chạy trên máy: dựng CSV, ghi vào thư mục tạm của ứng dụng, mở bảng
/// chia sẻ. Sổ từ trống thì báo và không mở bảng chia sẻ (bảng Ca biên).
class VocabExport {
  VocabExport({LearningRepository? learning})
      : _learning = learning ?? GetIt.instance.get<LearningRepository>();

  final LearningRepository _learning;

  Future<void> run() async {
    final items = _learning.items;
    if (items.isEmpty) {
      AppFeedback.instance.showToast(S.current.settingsExportEmpty);

      return;
    }

    try {
      final csv = const VocabCsv().build(
        items: items,
        headers: [
          S.current.csvColLemma,
          S.current.csvColForm,
          S.current.csvColSense,
          S.current.csvColSentence,
          S.current.csvColTitle,
          S.current.csvColLink,
          S.current.csvColDate,
        ],
        formatDate: GaplaiFormat.dateFull,
      );
      final name = S.current.csvFileName(
        'gaplai',
        DateFormat('yyyy-MM-dd').format(DateTime.now()),
      );
      final dir = await Directory.systemTemp.createTemp('gaplai_export');
      final file = File('${dir.path}/$name');
      await file.writeAsBytes(utf8.encode(csv), flush: true);
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'text/csv', name: name)],
      );
      // Tệp đã tạo và bảng chia sẻ đã mở (events.json).
      await GetIt.instance
          .get<AnalyticsRepository>()
          .track(AnalyticsEvent.vocabExported);
    } catch (_) {
      AppFeedback.instance.showToast(S.current.settingsExportError);
    }
  }
}
