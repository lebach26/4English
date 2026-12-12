import 'entity/gaplai_entities.dart';

/// Bài mẫu cài sẵn — requirements YC-1.13, YC-7.4.
///
/// Nội dung lấy đúng bài "Remote work, five years on" của high-fidelity 0.8 và
/// prototype 0.6. Requirements muốn một bài từ nguồn công cộng (VOA Learning
/// English, có ghi nguồn); khi chọn xong bài thật, chỉ cần thay hằng số ở đây.
class SampleArticle {
  const SampleArticle._();

  static const String id = 'sample:remote-work';
  static const String url = 'https://worknotes.example/remote-work';
  static const String domain = 'worknotes.example';
  static const String title = 'Remote work, five years on';

  /// Từ được chọn sẵn cho gợi ý tại chỗ (YC-7.4).
  static const String coachWord = 'negotiate';

  static const List<String> paragraphs = [
    'Five years after offices emptied, the argument has moved on. The '
        'question is no longer whether people can work from home, but how '
        'teams decide when to meet.',
    'Employees now negotiate their working hours with managers, and most '
        'prefer a flexible schedule.',
    'Last spring, the company rolled out a policy that let teams pick their '
        'own core hours. Managers were reluctant at first.',
    'Most prefer a flexible schedule, and the people who return to the office '
        'do it for the company, not the desk.',
  ];

  static Article create(DateTime now) => Article(
        id: id,
        url: url,
        title: title,
        domain: domain,
        paragraphs: paragraphs,
        isSample: true,
        origin: 'sample',
        firstOpenedAt: now,
        lastReadAt: now,
      );
}
