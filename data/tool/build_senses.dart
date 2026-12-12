// Dựng tệp nghĩa có cấu trúc `app/assets/data/vocab_senses.bin` từ FVDP.
//
//   cd data
//   dart run tool/build_senses.dart <anhviet109K.txt> <words.json> <out.bin>
//
// - <anhviet109K.txt>: Từ điển Anh–Việt của Free Vietnamese Dictionary Project
//   (FVDP, Hồ Ngọc Đức; GPL). Cùng nguồn với cột `meaning_vi` của gói từ điển
//   hiện có (tools/vocab_pipeline/build_vocab.py), nên không thêm nguồn dữ
//   liệu hay giấy phép mới. Gói hiện có làm phẳng nghĩa (tối đa 3 nghĩa, một
//   từ loại); tệp này giữ đủ cấu trúc: từ loại → nghĩa → ví dụ Anh–Việt.
// - <words.json>: danh sách từ của gói hiện có (`vocabularies_full.json`,
//   mảng {word: …}) — chỉ dựng nghĩa cho các từ ứng dụng tra được.
//
// Không dùng Flutter; chạy được bằng Dart thường.
import 'dart:convert';
import 'dart:io';

import 'package:data/src/gaplai/sense_codec.dart';

const int maxSensesPerWord = 16;
const int maxExamplesPerSense = 2;
const int maxExampleLength = 160;

void main(List<String> args) {
  if (args.length != 3) {
    stderr.writeln('Dùng: dart run tool/build_senses.dart '
        '<anhviet109K.txt> <words.json> <out.bin>');
    exit(64);
  }
  final words = <String>{
    for (final e in jsonDecode(File(args[1]).readAsStringSync()) as List)
      if (e is Map && e['word'] is String) (e['word'] as String).toLowerCase(),
  };
  final parsed = FvdpParser().parse(File(args[0]).readAsLinesSync());

  final out = <String, Object?>{};
  var senseCount = 0;
  parsed.forEach((word, groups) {
    if (!words.contains(word)) {
      return;
    }
    final json = encodeGroups(groups);
    if (json.isNotEmpty) {
      out[word] = json;
      senseCount += groups.fold<int>(0, (s, g) => s + g.senses.length);
    }
  });

  final bytes = SenseCodec.encode(out);
  File(args[2]).writeAsBytesSync(bytes);
  stdout.writeln('Từ trong gói: ${words.length}; có nghĩa có cấu trúc: '
      '${out.length}; số nghĩa: $senseCount; '
      'tệp: ${(bytes.length / 1024).toStringAsFixed(0)} KB');
}

/// Nghĩa theo từ loại của một từ.
class SenseGroup {
  SenseGroup(this.pos);

  final String pos;
  final List<ParsedSense> senses = [];
}

class ParsedSense {
  ParsedSense(this.text, this.tags);

  final String text;
  final List<String> tags;
  final List<List<String>> examples = [];
}

List<Map<String, Object?>> encodeGroups(List<SenseGroup> groups) {
  final out = <Map<String, Object?>>[];
  var budget = maxSensesPerWord;
  for (final g in groups) {
    if (budget <= 0) {
      break;
    }
    final senses = g.senses.take(budget).toList();
    budget -= senses.length;
    if (senses.isEmpty) {
      continue;
    }
    out.add({
      'p': g.pos,
      's': [
        for (final s in senses)
          {
            'v': s.text,
            if (s.tags.isNotEmpty) 't': s.tags,
            if (s.examples.isNotEmpty)
              'e': s.examples.take(maxExamplesPerSense).toList(),
          },
      ],
    });
  }

  return out;
}

/// Đọc định dạng FVDP:
///
///     @word /ipa/
///     * loại từ
///     - nghĩa
///     =ví dụ+ dịch ví dụ
///     !thành ngữ          (bỏ qua: thành ngữ không phải nghĩa của từ)
///
/// Một từ có thể có nhiều khối `@word` (từ đồng hình, mục chuyên ngành) —
/// gộp lại theo thứ tự xuất hiện.
class FvdpParser {
  static final RegExp _head = RegExp(r'^@([^/]+?)\s*(/.*)?$');
  static final RegExp _leadingTag =
      RegExp(r'^\(\(?([^()]*(?:\([^()]*\))?[^()]*)\)\)?\s*,?\s*');

  Map<String, List<SenseGroup>> parse(List<String> lines) {
    final out = <String, List<SenseGroup>>{};
    List<SenseGroup>? groups;
    SenseGroup? group;
    ParsedSense? sense;
    var inIdiom = false;

    for (final raw in lines) {
      final line = raw.trimRight();
      if (line.isEmpty) {
        continue;
      }
      final first = line[0];
      if (first == '@') {
        final m = _head.firstMatch(line);
        final word = m?.group(1)?.trim().toLowerCase();
        if (word == null || word.isEmpty) {
          groups = null;
          continue;
        }
        groups = out.putIfAbsent(word, () => []);
        group = null;
        sense = null;
        inIdiom = false;
      } else if (groups == null) {
        continue;
      } else if (first == '*') {
        group = SenseGroup(posOf(line.substring(1).trim()));
        groups.add(group);
        sense = null;
        inIdiom = false;
      } else if (first == '!') {
        // Nghĩa và ví dụ sau dòng thành ngữ thuộc về thành ngữ đó.
        inIdiom = true;
        sense = null;
      } else if (first == '-' && !inIdiom) {
        if (group == null) {
          group = SenseGroup('');
          groups.add(group);
        }
        final parsed = splitTags(line.substring(1).trim());
        if (parsed.text.isNotEmpty) {
          sense = ParsedSense(parsed.text, parsed.tags);
          group.senses.add(sense);
        }
      } else if (first == '=' && !inIdiom && sense != null) {
        final body = line.substring(1);
        final plus = body.indexOf('+');
        final en = (plus < 0 ? body : body.substring(0, plus)).trim();
        final vi = plus < 0 ? '' : body.substring(plus + 1).trim();
        if (en.isNotEmpty && en.length <= maxExampleLength) {
          sense.examples.add([en, vi]);
        }
      }
    }
    out.removeWhere(
      (_, gs) => gs.every((g) => g.senses.isEmpty),
    );
    for (final gs in out.values) {
      gs.removeWhere((g) => g.senses.isEmpty);
    }

    return out;
  }

  /// "(thương nghiệp),  (chính trị) điều đình, đàm phán" →
  /// tags [thương nghiệp, chính trị], text "điều đình, đàm phán".
  static ({String text, List<String> tags}) splitTags(String s) {
    var text = s;
    final tags = <String>[];
    while (true) {
      final m = _leadingTag.firstMatch(text);
      if (m == null) {
        break;
      }
      final tag = m.group(1)!.trim();
      if (tag.isNotEmpty) {
        tags.add(tag);
      }
      text = text.substring(m.end).trimLeft();
    }
    text = text.replaceAll(RegExp(r'\s{2,}'), ' ').trim();

    return text.isEmpty
        ? (text: s.trim(), tags: const [])
        : (text: text, tags: tags);
  }

  /// Nhãn từ loại FVDP (tiếng Việt) → nhãn chung của ứng dụng.
  static String posOf(String vi) {
    final s = vi.toLowerCase();
    if (s.contains('ngoại động từ')) {
      return 'verb';
    }
    if (s.contains('nội động từ')) {
      return 'verb';
    }
    if (s.contains('động từ')) {
      return 'verb';
    }
    if (s.startsWith('tính từ')) {
      return 'adjective';
    }
    if (s.startsWith('phó từ') || s.startsWith('trạng từ')) {
      return 'adverb';
    }
    if (s.contains('danh từ')) {
      return 'noun';
    }
    if (s.contains('giới từ')) {
      return 'preposition';
    }
    if (s.contains('liên từ')) {
      return 'conjunction';
    }
    if (s.contains('đại từ')) {
      return 'pronoun';
    }
    if (s.contains('thán từ')) {
      return 'interjection';
    }
    if (s.contains('mạo từ')) {
      return 'article';
    }
    if (s.contains('viết tắt')) {
      return 'abbreviation';
    }

    return '';
  }
}
