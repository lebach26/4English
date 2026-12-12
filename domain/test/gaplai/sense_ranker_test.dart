import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

// Nghĩa lấy đúng từ FVDP (anhviet109K.txt), rút gọn.
const _light = [
  DictionarySense(
    pos: 'noun',
    text: 'ánh sáng, ánh sáng mặt trời, ánh sáng ban ngày',
  ),
  DictionarySense(
    pos: 'noun',
    text: 'nguồn ánh sáng, đèn đuốc',
    examples: [SenseExample('traffic lights', 'đèn giao thông')],
  ),
  DictionarySense(pos: 'adjective', text: 'sáng sủa, sáng'),
  DictionarySense(
    pos: 'adjective',
    text: 'nhạt (màu sắc)',
    examples: [SenseExample('light blue', 'xanh nhạt')],
  ),
  DictionarySense(
    pos: 'verb',
    text: 'đốt, thắp, châm, nhóm',
    examples: [SenseExample('to light a fire', 'nhóm lửa')],
  ),
];

const _bank = [
  DictionarySense(pos: 'noun', text: 'đê, gờ, ụ (đất, đá)'),
  DictionarySense(pos: 'noun', text: 'bờ (sông, hồ, kênh, lạch, ruộng...)'),
  DictionarySense(pos: 'verb', text: 'đắp bờ (để ngăn)'),
  DictionarySense(pos: 'noun', text: 'nhà ngân hàng'),
  DictionarySense(
    pos: 'noun',
    text: 'vốn (của) nhà cái',
    tags: ['đánh bài'],
  ),
  DictionarySense(
    pos: 'verb',
    text: 'gửi (tiền) vào ngân hàng; gửi tiền ở ngân hàng',
    examples: [
      SenseExample(
        'he banks one tenth of his salary every month',
        'anh ta gửi một phần mười tiền lương hàng tháng',
      ),
    ],
  ),
];

const _book = [
  DictionarySense(pos: 'noun', text: 'sách'),
  DictionarySense(pos: 'noun', text: 'sổ sách kế toán'),
  DictionarySense(
    pos: 'verb',
    text: 'giữ chỗ trước, mua vé trước',
    examples: [SenseExample('to book a seat', 'giữ chỗ trước')],
  ),
];

void main() {
  const ranker = SenseRanker();

  String top(
    List<DictionarySense> senses,
    String sentence,
    String surface, {
    String preferred = '',
  }) =>
      ranker
          .rank(
            senses: senses,
            sentence: sentence,
            surface: surface,
            preferred: preferred,
          )
          .ranked
          .first
          .sense
          .text;

  test('động từ sau "to"/động từ khuyết thiếu, danh từ sau mạo từ', () {
    expect(top(_light, 'We need to light a fire tonight.', 'light'),
        'đốt, thắp, châm, nhóm');
    expect(top(_book, 'You can book a table online.', 'book'),
        'giữ chỗ trước, mua vé trước');
    expect(top(_book, 'She is reading a book about Hanoi.', 'book'), 'sách');
  });

  test('tính từ sau từ chỉ mức độ', () {
    final r = ranker.rank(
      senses: _light,
      sentence: 'The bag is very light.',
      surface: 'light',
    );
    expect(r.ranked.first.sense.pos, 'adjective');
    expect(r.guessedPos, 'adjective');
  });

  test('từ trong câu trùng ví dụ của nghĩa: chọn nghĩa đó', () {
    expect(
      top(_light, 'Stop at the traffic light near the school.', 'light'),
      'nguồn ánh sáng, đèn đuốc',
    );
  });

  test('nghĩa phổ thông của gói hiện có làm tín hiệu ưu tiên', () {
    final r = ranker.rank(
      senses: _bank,
      sentence: 'The bank held rates at 5%.',
      surface: 'bank',
      preferred: '(Econ) Ngân hàng',
    );
    expect(r.ranked.first.sense.text, 'nhà ngân hàng');
  });

  test('nhãn hiếm bị hạ; thứ tự ổn định khi không có tín hiệu', () {
    final r = ranker.rank(
      senses: _bank,
      sentence: 'Bank.',
      surface: 'bank',
    );
    expect(r.ranked.last.sense.tags, ['đánh bài']);
    expect(r.confident, isFalse);
  });

  test('chỉ "tự tin" khi có bằng chứng từ câu và cách biệt rõ', () {
    final noContext = ranker.rank(
      senses: _bank,
      sentence: 'The river bank collapsed.',
      surface: 'bank',
      preferred: '(Econ) Ngân hàng',
    );
    // Câu không cho tín hiệu phân biệt hai danh từ: KHÔNG tự tin dù nghĩa
    // phổ thông được xếp đầu (giới hạn đã biết: không hiểu "river").
    expect(noContext.confident, isFalse);

    final clear = ranker.rank(
      senses: _book,
      sentence: 'Please book two seats for us.',
      surface: 'book',
    );
    expect(clear.confident, isTrue);
  });

  test('dạng chia của từ (light → lit chưa có; books, booked)', () {
    expect(top(_book, 'They booked a hotel.', 'booked'),
        'giữ chỗ trước, mua vé trước');
    expect(top(_book, 'The books are on the shelf.', 'books'), 'sách');
  });

  test('không có nghĩa có cấu trúc: trả rỗng, không lỗi', () {
    final r = ranker.rank(senses: const [], sentence: 'x', surface: 'x');
    expect(r.ranked, isEmpty);
    expect(r.confident, isFalse);
  });
}
