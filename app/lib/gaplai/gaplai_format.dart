import 'package:domain/domain.dart';
import 'package:intl/intl.dart';
import 'package:resources/resources.dart';

/// Chính sách quyền riêng tư đang dùng — một chỗ duy nhất cho OB-01, ST-02,
/// ST-04 và bản ghi đồng ý (YC-6.3).
class PolicyInfo {
  const PolicyInfo._();

  static const String version = '1.1';
  static final DateTime effectiveFrom = DateTime(2026, 10, 14);
}

/// Nhóm thời gian của Sổ từ và Lịch sử (YC-8.3, YC-10.5).
enum TimeGroup { today, yesterday, thisWeek, earlier }

/// Định dạng chữ dùng chung, lấy mẫu từ Bảng chữ (`fmt*`, `rel*`, `pos*`,
/// `form*`). Không gõ chữ cứng trong widget.
class GaplaiFormat {
  const GaplaiFormat._();

  static const String _locale = 'vi';

  /// Giá trị `{kind}` của `embedHidden` — Bảng chữ ghi đúng ba giá trị:
  /// "Video", "Nội dung nhúng", "Biểu mẫu".
  static String embedKind(EmbedKind kind) => switch (kind) {
        EmbedKind.video => 'Video',
        EmbedKind.embed => 'Nội dung nhúng',
        EmbedKind.form => 'Biểu mẫu',
      };

  static DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

  static int _daysBetween(DateTime from, DateTime to) =>
      (_day(to).difference(_day(from)).inHours / 24).round();

  /// "Thứ Tư, 15 tháng 10" — dòng ngày ở Hôm nay.
  static String dateLong(DateTime t) {
    final text = DateFormat(S.current.fmtDateLong, _locale).format(t);

    return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
  }

  /// "15/10".
  static String dateShort(DateTime t) =>
      DateFormat(S.current.fmtDateShort, _locale).format(t);

  /// "14/10/2026" — dòng xác nhận đồng ý, ngày lưu trong CSV.
  static String dateFull(DateTime t) =>
      DateFormat('dd/MM/yyyy', _locale).format(t);

  /// "hôm nay", "hôm qua", "6 ngày trước", "2 tháng trước" (YC-5.3).
  static String ago(DateTime t, DateTime now) {
    final days = _daysBetween(t, now);
    if (days <= 0) {
      return S.current.relToday;
    }
    if (days == 1) {
      return S.current.relYesterday;
    }
    if (days < 30) {
      return S.current.relDaysAgo(days);
    }

    return S.current.relMonthsAgo(days ~/ 30);
  }

  static TimeGroup groupOf(DateTime t, DateTime now) {
    final days = _daysBetween(t, now);
    if (days <= 0) {
      return TimeGroup.today;
    }
    if (days == 1) {
      return TimeGroup.yesterday;
    }
    if (days < 7) {
      return TimeGroup.thisWeek;
    }

    return TimeGroup.earlier;
  }

  static String groupLabel(TimeGroup group) {
    switch (group) {
      case TimeGroup.today:
        return S.current.groupToday;
      case TimeGroup.yesterday:
        return S.current.groupYesterday;
      case TimeGroup.thisWeek:
        return S.current.groupThisWeek;
      case TimeGroup.earlier:
        return S.current.groupEarlier;
    }
  }

  /// Nhãn từ loại tiếng Việt; trả lại nguyên chữ khi gói từ điển dùng nhãn lạ.
  static String partOfSpeech(String pos) {
    switch (pos.trim().toLowerCase()) {
      case 'noun':
      case 'n':
        return S.current.posNoun;
      case 'verb':
      case 'v':
        return S.current.posVerb;
      case 'adjective':
      case 'adj':
        return S.current.posAdj;
      case 'adverb':
      case 'adv':
        return S.current.posAdv;
      case 'phrasal verb':
        return S.current.posPhrasalVerb;
      case 'idiom':
        return S.current.posIdiom;
      case 'preposition':
      case 'prep':
        return S.current.posPrep;
      case 'conjunction':
      case 'conj':
        return S.current.posConj;
      case 'pronoun':
      case 'pron':
        return S.current.posPron;
      case 'interjection':
        return S.current.posInterj;
      case 'determiner':
        return S.current.posDet;
      default:
        return pos;
    }
  }

  /// Dòng dạng từ dưới đầu bảng tra (YC-2.2), `null` khi là từ gốc.
  static String? formLine(LookupResult result) {
    final entry = result.entry;
    if (entry == null) {
      return null;
    }
    final form = result.surface;
    final lemma = entry.lemma;
    if (form.toLowerCase() == lemma.toLowerCase()) {
      return null;
    }

    switch (result.form) {
      case WordForm.base:
        return null;
      case WordForm.past:
        return S.current.formPast(form, lemma);
      case WordForm.pastParticiple:
        return S.current.formPastParticiple(form, lemma);
      case WordForm.plural:
        return S.current.formPlural(form, lemma);
      case WordForm.ing:
        return S.current.formIng(form, lemma);
      case WordForm.thirdPerson:
        return S.current.formThirdPerson(form, lemma);
      case WordForm.comparative:
        return S.current.formComparative(form, lemma);
      case WordForm.superlative:
        return S.current.formSuperlative(form, lemma);
    }
  }

  /// Thời lượng ước tính của một lượt Gặp lại, tính theo phút (khoảng 25 giây
  /// mỗi thẻ; tối thiểu 1 phút).
  static int reviewMinutes(int cards) =>
      cards <= 0 ? 0 : ((cards * 25) / 60).ceil();

  /// Số phút đọc ước tính (200 từ mỗi phút) — dòng nguồn của màn đọc.
  static int readingMinutes(List<String> paragraphs) {
    final words = paragraphs.fold<int>(
      0,
      (sum, p) =>
          sum + p.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length,
    );

    return words <= 0 ? 1 : (words / 200).ceil();
  }
}
