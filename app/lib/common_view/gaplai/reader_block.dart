import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../app.dart';

/// Gaplai Design System — khối nội dung trong bài
///
/// Hệ thống thiết kế 0.3.1, thành phần gốc `ReaderBlock`:
///
/// | Khối | Tra | Tô | Hiển thị |
/// |---|---|---|---|
/// | Tiêu đề bài | Có | Có | `readTitle` 26/34 |
/// | Đoạn, danh sách, trích dẫn | Có | Có | `readBody` theo cỡ người dùng chọn (16–24), dòng 1,62, khoảng đoạn 0,8 dòng |
/// | Liên kết | Có | Có | Gạch chân mảnh `ink2`; chạm là tra |
/// | Khối mã | Không | Không | `code` JetBrains Mono 13 |
///
/// Chữ bài KHÔNG theo hệ số cỡ chữ hệ thống: người dùng chỉnh riêng ở RD-03.
class ReaderParagraph extends StatelessWidget {
  const ReaderParagraph({
    required this.spans,
    this.fontSize = defaultFontSize,
    this.semanticsLabel,
    this.semanticsHint,
    this.onLookupInParagraph,
    this.lookupActionLabel,
    this.textKey,
    super.key,
  });

  /// Khoá gắn trực tiếp lên `Text` để đo khung câu bằng
  /// `RenderParagraph.getBoxesForSelection` (phục vụ việc cuộn bài khi mở
  /// bảng tra).
  final GlobalKey? textKey;

  /// Cỡ chữ bài mặc định ([AppType.readBody]); người dùng chỉnh 16–24.
  static const double defaultFontSize = 18;

  /// Dòng 1,62 theo thiết kế.
  static const double lineHeight = 1.62;

  /// Các đoạn chữ đã gắn dấu tô / nhận diện chạm từ.
  final List<InlineSpan> spans;

  final double fontSize;

  /// Khi bật trình đọc màn hình: nhãn là chữ của đoạn, thêm `srParagraphSaved`
  /// nếu đoạn có từ đã lưu.
  final String? semanticsLabel;

  /// `srParagraphHint` = "Chạm hai lần để chọn từ cần tra."
  final String? semanticsHint;

  /// Thao tác tùy chỉnh "Tra từ trong đoạn này" (`srLookupAction`).
  final VoidCallback? onLookupInParagraph;

  final String? lookupActionLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final text = Text.rich(
      TextSpan(children: spans),
      key: textKey,
      style: AppType.readBody.copyWith(
        color: colors.ink,
        fontSize: fontSize,
        height: lineHeight,
      ),
    );

    if (semanticsLabel == null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.s3 + 2),
        child: text,
      );
    }

    // Mỗi đoạn là MỘT điểm dừng của trình đọc màn hình, không phải từng từ:
    // bài 5.000 từ vẫn lướt được.
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s3 + 2),
      child: Semantics(
        container: true,
        label: semanticsLabel,
        hint: semanticsHint,
        onTap: onLookupInParagraph,
        customSemanticsActions: onLookupInParagraph == null
            ? null
            : {
                CustomSemanticsAction(label: lookupActionLabel ?? ''):
                    onLookupInParagraph!,
              },
        child: ExcludeSemantics(child: text),
      ),
    );
  }
}

/// Tiêu đề bài trong màn đọc — [AppType.readTitle] 26/34.
class ReaderTitle extends StatelessWidget {
  const ReaderTitle({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s3),
      child: Text(
        title,
        style: AppType.readTitle.copyWith(color: context.colors.ink),
      ),
    );
  }
}

/// Trích dẫn trong bài: vạch trái 3 px màu [AppColors.rule].
class ReaderQuote extends StatelessWidget {
  const ReaderQuote({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpace.s3 + 2),
      padding: const EdgeInsets.only(left: AppSpace.s3),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: colors.rule, width: AppBorder.progress),
        ),
      ),
      child: Text(
        text,
        style: AppType.readQuote.copyWith(color: colors.ink),
      ),
    );
  }
}

/// Khối mã trong bài: KHÔNG tra, KHÔNG tô; cuộn ngang trong khung.
///
/// Nhãn trình đọc màn hình: `codeBlockA11y`.
class ReaderCodeBlock extends StatelessWidget {
  const ReaderCodeBlock({
    required this.code,
    required this.semanticsLabel,
    super.key,
  });

  final String code;

  /// `codeBlockA11y` = "Khối mã".
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      label: semanticsLabel,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpace.s3 + 2),
        padding: const EdgeInsets.all(AppSpace.s3),
        decoration: BoxDecoration(
          color: colors.code,
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Text(
            code,
            style: AppType.code.copyWith(color: colors.ink),
          ),
        ),
      ),
    );
  }
}

/// Khung nhúng bị ẩn ở chế độ đọc: một dòng `embedHidden` kèm nút chữ
/// "Mở trang gốc" (`embedOpenOriginal`).
class ReaderEmbedPlaceholder extends StatelessWidget {
  const ReaderEmbedPlaceholder({
    required this.message,
    required this.openLabel,
    required this.onOpen,
    super.key,
  });

  final String message;
  final String openLabel;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpace.s3 + 2),
      padding: const EdgeInsets.all(AppSpace.s3),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: AppType.callout.copyWith(color: colors.ink2),
          ),
          AppButton.text(label: openLabel, onPressed: onOpen),
        ],
      ),
    );
  }
}

/// Một từ trong bài, kèm vị trí ký tự trong đoạn.
///
/// Vị trí dùng để lấy khung của câu bằng `RenderParagraph.getBoxesForSelection`
/// khi cần cuộn bài cho câu đang tra nằm trên mép tấm trượt.
@immutable
class ReaderWord {
  const ReaderWord({
    required this.text,
    required this.start,
    required this.end,
  });

  final String text;
  final int start;
  final int end;

  /// Dạng chuẩn hoá để so với danh sách từ đã lưu.
  String get key => text.toLowerCase();
}

/// Một câu trong đoạn: khoảng ký tự và các từ bên trong.
@immutable
class ReaderSentence {
  const ReaderSentence({
    required this.start,
    required this.end,
    required this.words,
  });

  final int start;
  final int end;
  final List<ReaderWord> words;
}

/// Một đoạn văn đã tách câu và tách từ.
@immutable
class ReaderBlockModel {
  const ReaderBlockModel({required this.text, required this.sentences});

  final String text;
  final List<ReaderSentence> sentences;

  /// Tách đoạn thành câu rồi thành từ.
  ///
  /// Tách câu ở `.`, `!`, `?` khi phía sau là khoảng trắng hoặc hết đoạn —
  /// đủ cho bài mẫu. Khối mã không đi qua đây (`ReaderBlock`: khối mã không
  /// tra, không tô).
  static ReaderBlockModel parse(String text) {
    final sentences = <ReaderSentence>[];
    var start = 0;

    void addSentence(int from, int to) {
      final slice = text.substring(from, to);
      if (slice.trim().isEmpty) {
        return;
      }

      final words = <ReaderWord>[];
      for (final match in RegExp(r"[A-Za-z][A-Za-z'’-]*").allMatches(slice)) {
        words.add(
          ReaderWord(
            text: match.group(0)!,
            start: from + match.start,
            end: from + match.end,
          ),
        );
      }

      sentences.add(ReaderSentence(start: from, end: to, words: words));
    }

    for (final match in _sentenceEnd.allMatches(text)) {
      if (!_isBoundary(text, match)) {
        continue;
      }
      addSentence(start, match.end);
      start = match.end;
    }
    addSentence(start, text.length);

    return ReaderBlockModel(text: text, sentences: sentences);
  }

  /// Dấu kết câu, kèm ngoặc kép/ngoặc đơn đóng ngay sau ("Stop." / ?") —
  /// để dấu ngoặc thuộc về câu trước.
  static final RegExp _sentenceEnd = RegExp(r'''[.!?…]+["'”’)\]]*(?=\s|$)''');

  /// Viết tắt thường gặp trong báo: dấu chấm sau chúng KHÔNG kết câu.
  static const Set<String> _abbreviations = {
    'mr',
    'mrs',
    'ms',
    'dr',
    'prof',
    'sr',
    'jr',
    'st',
    'mt',
    'vs',
    'gen',
    'gov',
    'sen',
    'rep',
    'lt',
    'col',
    'capt',
    'sgt',
    'rev',
    'fig',
    'approx',
    'inc',
    'ltd',
    'corp',
    'jan',
    'feb',
    'mar',
    'apr',
    'jun',
    'jul',
    'aug',
    'sep',
    'sept',
    'oct',
    'nov',
    'dec',
    'eg',
    'ie',
    'cf',
    'al',
  };

  /// Dấu chấm có thật sự kết câu không — câu sai thì bản dịch sai và câu gốc
  /// lưu vào sổ từ bị cắt ("Mr." / "Smith said…").
  static bool _isBoundary(String text, Match match) {
    final punct = match.group(0)!;
    final isPeriodOnly = !punct.contains(RegExp('[!?…]'));
    if (isPeriodOnly) {
      final before = RegExp(r'([A-Za-z][A-Za-z.]*)$')
          .firstMatch(text.substring(0, match.start));
      final token = before?.group(1) ?? '';
      final bare = token.replaceAll('.', '').toLowerCase();
      // "Mr.", "e.g.", "Jan." …
      if (_abbreviations.contains(bare)) {
        return false;
      }
      // Chữ cái viết tắt: "J. K. Rowling", "U.S.", "U.K." — một chữ cái, hoặc
      // các chữ cái cách nhau bằng dấu chấm.
      if (RegExp(r'^[A-Za-z]$').hasMatch(token) ||
          RegExp(r'^([A-Za-z]\.)+[A-Za-z]$').hasMatch(token)) {
        // Trừ khi rõ ràng sang câu mới với một từ thường gặp đầu câu.
        final next = RegExp(r'^\s+(\S+)').firstMatch(
          text.substring(match.end),
        );
        final nextWord = next?.group(1) ?? '';
        if (!_sentenceStarters.contains(nextWord)) {
          return false;
        }
      }
    }
    // Sau dấu là chữ thường: không phải câu mới ("approx. five", "… and").
    final rest = text.substring(match.end).trimLeft();
    if (rest.isNotEmpty && RegExp('^[a-z]').hasMatch(rest)) {
      return false;
    }

    return true;
  }

  /// Từ mở đầu câu thường gặp — "in the U.S. The plan…" vẫn tách được.
  static const Set<String> _sentenceStarters = {
    'The',
    'A',
    'An',
    'It',
    'He',
    'She',
    'They',
    'We',
    'I',
    'This',
    'That',
    'But',
    'And',
    'In',
    'On',
    'At',
    'For',
    'However',
    'There',
    'Its',
    'His',
    'Her',
    'Their',
    'Our',
    'Many',
    'Some',
    'Most',
    'When',
    'If',
    'As',
  };

  /// Câu chứa từ [word], dùng làm câu gốc khi lưu.
  ReaderSentence? sentenceOf(ReaderWord word) {
    for (final sentence in sentences) {
      if (word.start >= sentence.start && word.end <= sentence.end) {
        return sentence;
      }
    }

    return null;
  }
}

/// Gaplai Design System — chữ trong bài có thể chạm để tra
///
/// Ngoại lệ duy nhất của quy tắc vùng chạm 48: "từ trong bài, vùng chạm là
/// chiều cao dòng để không chồng lên từ bên cạnh".
class ReaderText {
  const ReaderText._();

  /// Dựng span cho một đoạn đã tách câu, tách từ.
  ///
  /// - Từ trong [savedWords] được tô dấu tô ([HighlightMark]). Khi có
  ///   [savedWordStarts] (vị trí đầu từ đã tính sẵn theo từ gốc và cụm từ,
  ///   YC-2.10) thì dùng nó thay cho [savedWords].
  /// - [activeRange]: các từ đang được kéo chọn (YC-2.1a).
  /// - [activeWord] là từ đang mở bảng tra: nền [AppColors.hlPressed].
  /// - [currentSentence] là câu đang tra: nền [AppColors.accentSoft] trải hết
  ///   câu, kể cả khi câu xuống dòng.
  /// - [recognizerFor] để chỗ gọi tự tạo và tự `dispose` recognizer; tạo
  ///   recognizer trong `build` sẽ rò bộ nhớ khi bài có vài nghìn từ.
  static List<InlineSpan> buildBlock({
    required ReaderBlockModel model,
    required AppColors colors,
    required TextStyle style,
    Set<String> savedWords = const {},
    Set<int>? savedWordStarts,
    ReaderWord? activeWord,
    TextRange? activeRange,
    ReaderSentence? currentSentence,
    GestureRecognizer? Function(ReaderWord word)? recognizerFor,
    List<TextRange> linkRanges = const [],
  }) {
    final spans = <InlineSpan>[];
    var cursor = 0;

    // Chữ trong liên kết: gạch chân mảnh màu chữ phụ, không dùng màu nhấn để
    // không lẫn với dấu tô (YC-1.5a). Chạm vẫn là tra.
    bool inLink(int start, int end) => linkRanges.any(
          (r) => start >= r.start && end <= r.end,
        );
    TextStyle linked(TextStyle base, int start, int end) =>
        linkRanges.isEmpty || !inLink(start, end)
            ? base
            : base.copyWith(
                decoration: TextDecoration.underline,
                decorationColor: colors.ink2,
                decorationThickness: 1,
              );

    for (final sentence in model.sentences) {
      final isCurrent =
          currentSentence != null && currentSentence.start == sentence.start;
      // Nền câu đang tra: đặt ở từng span để vẫn trải đúng khi câu xuống dòng.
      final sentenceStyle = isCurrent
          ? style.copyWith(backgroundColor: colors.accentSoft)
          : style;

      if (sentence.start > cursor) {
        spans.add(TextSpan(text: model.text.substring(cursor, sentence.start)));
      }

      var inner = sentence.start;
      for (final word in sentence.words) {
        if (word.start > inner) {
          spans.add(
            TextSpan(
              text: model.text.substring(inner, word.start),
              style: linked(sentenceStyle, inner, word.start),
            ),
          );
        }

        final isActive =
            (activeWord != null && activeWord.start == word.start) ||
                (activeRange != null &&
                    word.start >= activeRange.start &&
                    word.end <= activeRange.end);
        final isSaved = savedWordStarts != null
            ? savedWordStarts.contains(word.start)
            : savedWords.contains(word.key);
        final recognizer = recognizerFor?.call(word);

        if (isSaved || isActive) {
          spans.add(
            HighlightMark.inline(
              text: word.text,
              colors: colors,
              style: sentenceStyle,
              state: isActive ? HighlightState.active : HighlightState.normal,
              recognizer: recognizer,
            ),
          );
        } else {
          spans.add(
            TextSpan(
              text: word.text,
              style: linked(sentenceStyle, word.start, word.end),
              recognizer: recognizer,
            ),
          );
        }

        inner = word.end;
      }

      if (inner < sentence.end) {
        spans.add(
          TextSpan(
            text: model.text.substring(inner, sentence.end),
            style: sentenceStyle,
          ),
        );
      }

      cursor = sentence.end;
    }

    if (cursor < model.text.length) {
      spans.add(TextSpan(text: model.text.substring(cursor)));
    }

    return spans;
  }
}
