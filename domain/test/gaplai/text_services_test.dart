import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Lemmatizer — YC-2.2, YC-2.13', () {
    const lemmatizer = Lemmatizer();

    test('chuẩn hóa dấu câu, sở hữu cách và viết tắt', () {
      expect(lemmatizer.normalize('“Negotiate,”'), 'negotiate');
      expect(lemmatizer.normalize("company's"), 'company');
      expect(lemmatizer.normalize('don’t'), 'do');
      expect(lemmatizer.normalize("can't"), 'can');
      expect(lemmatizer.normalize("it's"), 'it');
      expect(lemmatizer.normalize('...'), '');
    });

    test('quy về từ gốc kèm dạng từ', () {
      expect(
        lemmatizer.candidates('ran'),
        contains(const LemmaCandidate('run', WordForm.past)),
      );
      expect(
        lemmatizer.candidates('children'),
        contains(const LemmaCandidate('child', WordForm.plural)),
      );
      expect(lemmatizer.lemmasOf('negotiated'), contains('negotiate'));
      expect(lemmatizer.lemmasOf('rolled'), contains('roll'));
      expect(lemmatizer.lemmasOf('running'), contains('run'));
      expect(lemmatizer.lemmasOf('studies'), contains('study'));
      expect(lemmatizer.lemmasOf('happier'), contains('happy'));
      expect(lemmatizer.candidates('schedule').first.lemma, 'schedule');
    });

    test('một dạng ứng với nhiều từ gốc (YC-2.3)', () {
      final lemmas = lemmatizer.lemmasOf('better');

      expect(lemmas, containsAll(['better', 'good', 'well']));
    });
  });

  group('LinkParser — YC-1.2, 1.3, 1.7, 10.4', () {
    const parser = LinkParser();

    test('chuỗi không phải link bị từ chối', () {
      expect(parser.parse('abc'), isA<InvalidLink>());
      expect(parser.parse(''), isA<InvalidLink>());
      expect(parser.parse('ftp://a.vn/x'), isA<InvalidLink>());
      expect(parser.parse('https://localhost'), isA<InvalidLink>());
    });

    test('lấy link đầu tiên trong đoạn chữ được chia sẻ', () {
      final result = parser.parse(
        'Đọc bài này hay lắm https://www.bbc.com/news/a-1?utm_source=x. '
        'và https://second.example/b',
      );

      expect(result, isA<ValidLink>());
      result as ValidLink;
      expect(result.url, 'https://www.bbc.com/news/a-1?utm_source=x');
      expect(result.domain, 'bbc.com');
      expect(result.id, 'bbc.com/news/a-1');
    });

    test('hai link cùng bài sau khi bỏ tham số theo dõi có cùng id', () {
      final a = parser.parse('https://example.com/post/?utm_medium=s&b=2&a=1');
      final b = parser.parse('http://www.example.com/post?a=1&b=2#top');

      expect((a as ValidLink).id, (b as ValidLink).id);
    });

    test('PDF, video, ảnh là nội dung chưa hỗ trợ', () {
      final pdf = parser.parse('https://a.example/files/report.PDF');
      final video = parser.parse('https://a.example/v/clip.mp4');

      expect(pdf, isA<UnsupportedLink>());
      expect((pdf as UnsupportedLink).kind, 'PDF');
      expect((video as UnsupportedLink).kind, 'video');
    });

    test('link bắt đầu bằng www. được thêm https://', () {
      final result = parser.parse('www.example.com/a');

      expect((result as ValidLink).url, 'https://www.example.com/a');
    });
  });

  group('VocabCsv — YC-6.10', () {
    test('UTF-8 có BOM, một dòng mỗi câu gốc, thoát dấu phẩy và ngoặc kép', () {
      final saved = DateTime(2026, 10, 14);
      final csv = const VocabCsv().build(
        items: [
          SavedItem(
            id: '1',
            lemma: 'negotiate',
            createdAt: saved,
            review: ReviewSchedule(dueAt: saved),
            sentences: [
              SourceSentence(
                id: 's1',
                surface: 'negotiate',
                sentence: 'They negotiate, "politely".',
                sense: 'thương lượng',
                savedAt: saved,
                articleTitle: 'Remote work',
                articleUrl: 'https://worknotes.example/a',
              ),
            ],
          ),
        ],
        headers: const ['a', 'b', 'c', 'd', 'e', 'f', 'g'],
        formatDate: (d) => '${d.day}/${d.month}/${d.year}',
      );

      expect(csv.startsWith('\uFEFF'), isTrue);
      final lines = csv.substring(1).split('\r\n');
      expect(lines[0], 'a,b,c,d,e,f,g');
      expect(
        lines[1],
        'negotiate,negotiate,thương lượng,"They negotiate, ""politely"".",'
        'Remote work,https://worknotes.example/a,14/10/2026',
      );
    });
  });
}
