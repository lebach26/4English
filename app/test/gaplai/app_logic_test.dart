import 'package:app/app.dart';
import 'package:app/gaplai/saved_word_matcher.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:resources/resources.dart';

import 'helpers.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi');
    await S.load(const Locale('vi'));
  });

  final now = DateTime(2026, 10, 15, 10);

  group('Listing.vocab — YC-8.3', () {
    final items = [
      TestData.item('negotiate', savedAt: now),
      TestData.item('reluctant',
          savedAt: now.subtract(const Duration(days: 1))),
      TestData.item('schedule',
          savedAt: now.subtract(const Duration(days: 20))),
    ];

    test('Mới nhất: nhóm Hôm nay, Tuần này, Trước đó; không có Hôm qua', () {
      final rows = Listing.vocab(
        items: items,
        sort: VocabSort.newest,
        query: '',
        now: now,
      );
      final groups = rows.whereType<GroupRow<SavedItem>>().map((r) => r.group);

      expect(groups, [TimeGroup.today, TimeGroup.thisWeek, TimeGroup.earlier]);
    });

    test('A–Z: theo chữ cái, không nhóm', () {
      final rows = Listing.vocab(
        items: items,
        sort: VocabSort.az,
        query: '',
        now: now,
      );

      expect(rows.whereType<GroupRow<SavedItem>>(), isEmpty);
      expect(
        rows.whereType<ItemRow<SavedItem>>().map((r) => r.value.lemma),
        ['negotiate', 'reluctant', 'schedule'],
      );
    });

    test('tìm theo từ gốc và theo dạng trong bài', () {
      final rows = Listing.vocab(
        items: items,
        sort: VocabSort.newest,
        query: 'RELUC',
        now: now,
      );

      expect(
        rows.whereType<ItemRow<SavedItem>>().map((r) => r.value.lemma),
        ['reluctant'],
      );
      expect(
        Listing.vocab(items: items, sort: VocabSort.az, query: 'zzz', now: now),
        isEmpty,
      );
    });
  });

  group('Listing.history — YC-10.5', () {
    Article a(String id, {ArticleStatus status = ArticleStatus.reading}) =>
        Article(
          id: id,
          url: 'https://$id.example',
          title: 'Bài $id',
          domain: '$id.example',
          firstOpenedAt: now,
          lastReadAt: now,
          status: status,
        );

    test('lọc theo trạng thái và tìm theo tiêu đề hoặc nguồn', () {
      final articles = [a('one'), a('two', status: ArticleStatus.done)];

      List<String> ids(ArticleStatus? status, String q) => Listing.history(
            articles: articles,
            status: status,
            query: q,
            now: now,
          ).whereType<ItemRow<Article>>().map((r) => r.value.id).toList();

      expect(ids(null, ''), containsAll(['one', 'two']));
      expect(ids(ArticleStatus.done, ''), ['two']);
      expect(ids(ArticleStatus.reading, ''), ['one']);
      expect(ids(null, 'two.example'), ['two']);
    });
  });

  group('ArticleText — YC-8.9', () {
    test('câu đầu bài và câu tại vị trí đọc', () {
      const paragraphs = SampleArticle.paragraphs;

      expect(
        ArticleText.firstSentence(SampleArticle.create(now)),
        'Five years after offices emptied, the argument has moved on.',
      );
      expect(
        ArticleText.sentenceAt(paragraphs, 1),
        startsWith('Most prefer a flexible schedule'),
      );
      expect(ArticleText.sentenceAt(const [], 0.5), '');
    });
  });

  group('Tách câu (câu được dịch và câu gốc được lưu)', () {
    List<String> sentencesOf(String text) {
      final block = ReaderBlockModel.parse(text);

      return [
        for (final s in block.sentences) text.substring(s.start, s.end).trim(),
      ];
    }

    test('tên có danh xưng, chữ viết tắt, tên viết tắt không bị cắt', () {
      expect(
        sentencesOf('Mr. Smith met Dr. Jones in the U.S. capital on Monday. '
            'J. K. Rowling was not there.'),
        [
          'Mr. Smith met Dr. Jones in the U.S. capital on Monday.',
          'J. K. Rowling was not there.',
        ],
      );
    });

    test('ngoặc kép đóng thuộc về câu trước; ?, !, … vẫn kết câu', () {
      expect(
        sentencesOf('He said, “We will win.” Nobody believed him! Why? '
            'Time will tell…'),
        [
          'He said, “We will win.”',
          'Nobody believed him!',
          'Why?',
          'Time will tell…',
        ],
      );
    });

    test('viết tắt cuối câu rồi sang câu mới vẫn tách', () {
      expect(
        sentencesOf('Prices rose in the U.S. The rest of the world followed.'),
        [
          'Prices rose in the U.S.',
          'The rest of the world followed.',
        ],
      );
    });

    test('số thập phân, chữ thường sau dấu chấm: không tách', () {
      expect(
        sentencesOf('Growth hit 3.5 percent, approx. five times more. '
            'Banks agreed.'),
        ['Growth hit 3.5 percent, approx. five times more.', 'Banks agreed.'],
      );
    });

    test('câu thường vẫn như cũ', () {
      expect(
        sentencesOf('Employees now negotiate their hours. Most prefer it.'),
        ['Employees now negotiate their hours.', 'Most prefer it.'],
      );
    });
  });

  group('SavedWordMatcher — YC-2.10', () {
    test('tô dạng chia của từ đã lưu và cụm liền nhau', () {
      final matcher = SavedWordMatcher([
        TestData.item('negotiate'),
        TestData.item('roll out'),
      ]);
      final block = ReaderBlockModel.parse(
        'They negotiated. The company rolled out a plan and rolled it out.',
      );
      final starts = matcher.savedStartsIn(block);
      final highlighted = [
        for (final s in block.sentences)
          for (final w in s.words)
            if (starts.contains(w.start)) w.text,
      ];

      // "rolled it out" bị tách: Bản 0 không cần tô (YC-2.10).
      expect(highlighted, ['negotiated', 'rolled', 'out']);
      expect(matcher.lemmasIn([block]), {'negotiate', 'roll out'});
    });
  });

  group('GaplaiFormat', () {
    test('thời gian tương đối và nhãn dạng từ (YC-5.3, YC-2.2)', () {
      expect(GaplaiFormat.ago(now, now), S.current.relToday);
      expect(
        GaplaiFormat.ago(now.subtract(const Duration(days: 1)), now),
        S.current.relYesterday,
      );
      expect(
        GaplaiFormat.ago(now.subtract(const Duration(days: 6)), now),
        S.current.relDaysAgo(6),
      );
      expect(
        GaplaiFormat.formLine(const LookupResult(
          surface: 'ran',
          form: WordForm.past,
          entry: DictionaryEntry(lemma: 'run', senses: []),
        )),
        S.current.formPast('ran', 'run'),
      );
      expect(GaplaiFormat.partOfSpeech('verb'), S.current.posVerb);
      expect(GaplaiFormat.dateLong(now), startsWith('Thứ'));
    });
  });

  group('AppFeedback — YC-8.5, YC-5.13', () {
    testWidgets('thanh Hoàn tác tự ẩn sau 5 giây và xác nhận thao tác', (
      tester,
    ) async {
      var undone = false;
      var expired = false;
      AppFeedback.instance.showUndo(
        'x',
        onUndo: () => undone = true,
        onExpire: () => expired = true,
      );
      expect(AppFeedback.instance.undo.value, isNotNull);

      await tester.pump(const Duration(seconds: 4));
      expect(AppFeedback.instance.undo.value, isNotNull);
      await tester.pump(const Duration(seconds: 2));

      expect(AppFeedback.instance.undo.value, isNull);
      expect(expired, isTrue);
      expect(undone, isFalse);
    });

    testWidgets('8 giây khi bật trình đọc màn hình; bấm Hoàn tác thì hủy', (
      tester,
    ) async {
      var undone = false;
      AppFeedback.instance.showUndo(
        'x',
        onUndo: () => undone = true,
        screenReader: true,
      );
      await tester.pump(const Duration(seconds: 6));
      expect(AppFeedback.instance.undo.value, isNotNull);

      AppFeedback.instance.performUndo();
      expect(undone, isTrue);
      expect(AppFeedback.instance.undo.value, isNull);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('thanh mới thay thanh cũ; thao tác cũ được xác nhận', (
      tester,
    ) async {
      var firstExpired = false;
      AppFeedback.instance.showUndo(
        'a',
        onUndo: () {},
        onExpire: () => firstExpired = true,
      );
      AppFeedback.instance.showUndo('b', onUndo: () {});

      expect(firstExpired, isTrue);
      expect(AppFeedback.instance.undo.value!.message, 'b');
      await tester.pump(const Duration(seconds: 6));
    });
  });
}
