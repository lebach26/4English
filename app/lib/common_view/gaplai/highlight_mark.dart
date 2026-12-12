import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../app.dart';

/// Trạng thái của dấu tô — Hệ thống thiết kế 0.3.1, thành phần `HighlightMark`.
enum HighlightState {
  /// Nền [AppColors.hl], gạch liền 2 px [AppColors.hlLine].
  normal,

  /// Nền [AppColors.hlPressed] khi bảng tra đang mở cho từ này.
  active,

  /// Nền lan từ trái sang phải 220 ms ([AppMotion.saveMark]).
  justSaved,
}

/// Gaplai Design System — dấu tô (từ đã lưu)
///
/// Hệ thống thiết kế 0.3.1, thành phần gốc `HighlightMark`:
///
/// > Nền `hl`, gạch liền 2 px `hlLine`, bo `mark` 3, đệm ngang 2; không hiện
/// > nghĩa (YC-2.10).
///
/// Vàng chỉ dùng cho dấu tô, và dấu tô LUÔN có gạch chân (nguyên tắc "Vàng
/// chỉ cho dấu tô" + yêu cầu "Không chỉ dựa vào màu").
///
/// Dùng trong câu chữ dài thì gọi [HighlightMark.inline] để lấy
/// `WidgetSpan`/`TextSpan` ghép vào `RichText`.
class HighlightMark extends StatelessWidget {
  const HighlightMark({
    required this.text,
    this.state = HighlightState.normal,
    this.textStyle,
    super.key,
  });

  final String text;
  final HighlightState state;

  /// Mặc định [AppType.readBody] khi nằm trong bài; truyền style khác khi dùng
  /// làm "hình minh họa bằng chữ" ở trạng thái trống.
  final TextStyle? textStyle;

  /// Trang trí nền + gạch chân của dấu tô, dùng chung cho mọi nơi tô chữ.
  static BoxDecoration decoration(AppColors colors, HighlightState state) {
    return BoxDecoration(
      color: state == HighlightState.active ? colors.hlPressed : colors.hl,
      borderRadius: BorderRadius.circular(AppRadius.mark),
      border: Border(
        bottom: BorderSide(color: colors.hlLine, width: AppBorder.mark),
      ),
    );
  }

  /// Dấu tô nằm giữa dòng chữ — dùng trong `RichText`/`Text.rich`.
  ///
  /// Không dùng `WidgetSpan` để chữ vẫn ngắt dòng tự nhiên theo ranh giới từ;
  /// cụm xuống dòng sẽ tự tách thành hai đoạn, mỗi đoạn vẫn có gạch chân.
  static TextSpan inline({
    required String text,
    required AppColors colors,
    required TextStyle style,
    HighlightState state = HighlightState.normal,
    GestureRecognizer? recognizer,
  }) {
    return TextSpan(
      text: text,
      recognizer: recognizer,
      style: style.copyWith(
        color: colors.ink,
        backgroundColor:
            state == HighlightState.active ? colors.hlPressed : colors.hl,
        decoration: TextDecoration.underline,
        decorationColor: colors.hlLine,
        decorationThickness: AppBorder.mark,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = (textStyle ?? AppType.readBody).copyWith(color: colors.ink);

    final mark = Container(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      decoration: decoration(colors, state),
      child: Text(text, style: style),
    );

    if (state != HighlightState.justSaved) {
      return mark;
    }

    // Vừa lưu: nền lan từ trái sang phải 220 ms, giảm chuyển động thì hiện ngay.
    return _SpreadIn(child: mark);
  }
}

/// Nền dấu tô lan từ trái sang phải — [AppMotion.saveMark] + decelerate.
class _SpreadIn extends StatefulWidget {
  const _SpreadIn({required this.child});

  final Widget child;

  @override
  State<_SpreadIn> createState() => _SpreadInState();
}

class _SpreadInState extends State<_SpreadIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.saveMark,
  );

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (context.reduceMotion) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => ClipRect(
        clipper: _LeftToRightClipper(
          AppMotion.decelerate.transform(_controller.value),
        ),
        child: child,
      ),
      child: widget.child,
    );
  }
}

class _LeftToRightClipper extends CustomClipper<Rect> {
  const _LeftToRightClipper(this.progress);

  final double progress;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(
        0,
        0,
        size.width * progress,
        size.height,
      );

  @override
  bool shouldReclip(_LeftToRightClipper oldClipper) =>
      oldClipper.progress != progress;
}

/// Gaplai Design System — câu đang tra
///
/// Hệ thống thiết kế 0.3.1, mục "Câu đang tra": câu nền [AppColors.accentSoft],
/// từ nền [AppColors.hlPressed].
class CurrentSentenceBackground extends StatelessWidget {
  const CurrentSentenceBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.accentSoft,
        borderRadius: BorderRadius.circular(AppRadius.mark),
      ),
      child: child,
    );
  }
}
