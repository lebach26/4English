import 'package:flutter/material.dart';

import '../../app.dart';

/// Trạng thái nút phát âm — Hệ thống thiết kế 0.3.1, thành phần `AudioButton`.
enum AudioButtonState {
  /// Tròn 40, viền 1,5 accent, biểu tượng play 16; vùng chạm 48.
  ready,

  /// Nền accent, biểu tượng dừng màu onAccent; chạm để dừng.
  playing,

  /// Vòng xoay thay biểu tượng; chỉ khi dùng giọng của máy, thường dưới 300 ms.
  preparing,

  /// Viền rule, biểu tượng ink2; chạm hiện thông báo `audioNoVoice`.
  unavailable,
}

/// Gaplai Design System — nút phát âm
///
/// Hệ thống thiết kế 0.3.1:
///
/// > Cả ứng dụng một nguồn âm thanh tại một thời điểm; không bao giờ tự phát.
///
/// Nhãn trình đọc màn hình lấy từ Bảng chữ: `a11yPlay` khi dùng được,
/// `a11yAudioUnavailable` khi không.
class AudioButton extends StatelessWidget {
  const AudioButton({
    required this.onTap,
    required this.semanticsLabel,
    this.state = AudioButtonState.ready,
    super.key,
  });

  final VoidCallback? onTap;

  /// `a11yPlay(word)` hoặc `a11yAudioUnavailable`.
  final String semanticsLabel;

  final AudioButtonState state;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final Color borderColor;
    final Color? background;
    final Color foreground;

    switch (state) {
      case AudioButtonState.ready:
      case AudioButtonState.preparing:
        borderColor = colors.accent;
        background = null;
        foreground = colors.accent;
      case AudioButtonState.playing:
        borderColor = colors.accent;
        background = colors.accent;
        foreground = colors.onAccent;
      case AudioButtonState.unavailable:
        borderColor = colors.rule;
        background = null;
        foreground = colors.ink2;
    }

    return AppTapTarget(
      onTap: onTap,
      semanticsLabel: semanticsLabel,
      child: Container(
        width: AppSize.play,
        height: AppSize.play,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background,
          shape: BoxShape.circle,
          border: Border.all(color: borderColor, width: AppBorder.control),
        ),
        child: state == AudioButtonState.preparing
            ? SizedBox(
                width: AppSpace.s4,
                height: AppSpace.s4,
                child: CircularProgressIndicator(
                  strokeWidth: AppBorder.control,
                  color: foreground,
                ),
              )
            : Icon(
                state == AudioButtonState.playing
                    ? AppIcons.pause
                    : AppIcons.play,
                size: AppSpace.s4,
                color: foreground,
              ),
      ),
    );
  }
}
