import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — trạng thái trống
///
/// Hệ thống thiết kế 0.3.1, thành phần gốc `EmptyState`:
///
/// > Cấu trúc cố định: (tùy chọn) một câu minh họa chữ có chân có dấu tô; tiêu
/// > đề `titleS`; một câu nói việc tiếp theo; nhiều nhất một nút viền. Không
/// > hình vẽ ở Bản 0.
///
/// Dùng ở: Sổ từ trống, tìm không thấy, Lịch sử trống và khi lọc không có bài,
/// Chi tiết bài chưa lưu từ, chỗ của thẻ Đọc tiếp khi không có bài (lời mời).
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.title,
    required this.body,
    this.illustrationText,
    this.illustrationHighlight,
    this.action,
    this.crossAxisAlignment = CrossAxisAlignment.start,
    super.key,
  });

  /// `titleS`.
  final String title;

  /// Một câu nói việc tiếp theo.
  final String body;

  /// "Hình minh họa bằng chữ": một câu tiếng Anh in bằng phông đọc, trong đó
  /// một phần được tô dấu tô. Bản 0 cố ý không dùng hình vẽ.
  final String? illustrationText;

  /// Phần của [illustrationText] được tô. Phải là một đoạn con của câu.
  final String? illustrationHighlight;

  /// Nhiều nhất MỘT nút, và là nút viền ([AppButton.secondary]).
  final Widget? action;

  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        if (illustrationText != null) ...[
          IllustrationSentence(
            text: illustrationText!,
            highlight: illustrationHighlight,
          ),
          const SizedBox(height: AppSpace.s5),
        ],
        Text(title, style: AppType.titleS.copyWith(color: colors.ink)),
        const SizedBox(height: AppSpace.s2),
        Text(body, style: AppType.bodyS.copyWith(color: colors.ink2)),
        if (action != null) ...[
          const SizedBox(height: AppSpace.s4),
          action!,
        ],
      ],
    );
  }
}

/// Gaplai Design System — câu minh họa bằng chữ
///
/// High-fidelity 0.8: "Một câu tiếng Anh có dấu tô làm 'hình minh họa' bằng
/// chữ" — cách thay cho ảnh minh họa ở Bản 0, dùng ở Hôm nay của người mới và
/// Sổ từ trống.
class IllustrationSentence extends StatelessWidget {
  const IllustrationSentence({
    required this.text,
    this.highlight,
    this.textStyle,
    super.key,
  });

  final String text;
  final String? highlight;

  /// Mặc định [AppType.readQuote] (Literata 17).
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = (textStyle ?? AppType.readQuote).copyWith(color: colors.ink);
    final mark = highlight;

    if (mark == null || mark.isEmpty || !text.contains(mark)) {
      return Text(text, style: style);
    }

    final start = text.indexOf(mark);

    return Text.rich(
      TextSpan(
        style: style,
        children: [
          if (start > 0) TextSpan(text: text.substring(0, start)),
          HighlightMark.inline(text: mark, colors: colors, style: style),
          if (start + mark.length < text.length)
            TextSpan(text: text.substring(start + mark.length)),
        ],
      ),
    );
  }
}
