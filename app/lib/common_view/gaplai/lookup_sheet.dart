import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — đầu bảng tra
///
/// Hệ thống thiết kế 0.3.1, thành phần gốc `LookupSheet`, phần "Đầu":
///
/// > Từ (`word` 24/600), IPA (`ipa` Noto Sans 14, `ink2`), nút phát âm bên
/// > phải. Mở từ danh sách chọn từ: thêm nút chữ "Chọn từ khác" ở trên.
///
/// Ca biên "Từ rất dài": tiêu đề bảng tra xuống dòng, KHÔNG thu nhỏ chữ.
class LookupHeader extends StatelessWidget {
  const LookupHeader({
    required this.word,
    required this.audioSemanticsLabel,
    required this.onPlay,
    this.ipa,
    this.audioState = AudioButtonState.ready,
    this.formLine,
    this.backToWordsLabel,
    this.onBackToWords,
    super.key,
  });

  final String word;

  /// `a11yPlay(word)`.
  final String audioSemanticsLabel;

  final VoidCallback? onPlay;

  /// Phiên âm IPA — in bằng Noto Sans ([AppType.ipa]).
  final String? ipa;

  final AudioButtonState audioState;

  /// Dòng dạng từ khi từ trong bài là dạng biến đổi: `formPast`, `formPlural`…
  final String? formLine;

  /// `srBackToWords` = "Chọn từ khác" — chỉ khi mở từ danh sách chọn từ.
  final String? backToWordsLabel;

  final VoidCallback? onBackToWords;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (backToWordsLabel != null && onBackToWords != null)
          AppButton.text(label: backToWordsLabel!, onPressed: onBackToWords),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    word,
                    style: AppType.word.copyWith(color: colors.ink),
                  ),
                  if (ipa != null)
                    Text(
                      ipa!,
                      style: AppType.ipa.copyWith(color: colors.ink2),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            AudioButton(
              onTap: onPlay,
              semanticsLabel: audioSemanticsLabel,
              state: audioState,
            ),
          ],
        ),
        if (formLine != null) ...[
          const SizedBox(height: AppSpace.s1),
          Text(
            formLine!,
            style: AppType.caption.copyWith(color: colors.ink2),
          ),
        ],
      ],
    );
  }
}

/// Gaplai Design System — khung bản dịch câu
///
/// Hệ thống thiết kế 0.3.1:
///
/// > Khung `raised`, bo `inner` 16, đệm 12–14, dưới phần nghĩa; dòng ghi nguồn
/// > ML Kit (YC-3.7). Đang dịch: vòng xoay trong khung, phần còn lại vẫn dùng
/// > được.
///
/// Lỗi dịch nằm TRONG khung này, không làm hỏng phần nghĩa phía trên (YC-3.5).
class TranslationBox extends StatelessWidget {
  const TranslationBox({
    this.creditLabel,
    this.translation,
    this.loadingLabel,
    this.progress,
    this.errorMessage,
    this.retryLabel,
    this.onRetry,
    super.key,
  });

  /// `lookupMlKitCredit` = "Dịch trên máy bằng ML Kit". `null`/rỗng thì ẩn
  /// dòng ghi nguồn. Hệ thống thiết kế 0.3.1 yêu cầu ghi nguồn ML Kit
  /// (YC-3.7), nên đây chỉ là thu xếp tạm theo yêu cầu — bật lại bằng cách
  /// truyền lại `S.current.lookupMlKitCredit` ở chỗ gọi.
  final String? creditLabel;

  /// Bản dịch đã có.
  final String? translation;

  /// `lookupTranslating` hoặc `lookupModelLoading`.
  final String? loadingLabel;

  /// Tiến trình tải bộ dịch (0 → 1), kèm số phần trăm.
  final double? progress;

  /// `lookupTranslateError`, `lookupTranslateOffline`.
  final String? errorMessage;

  /// `commonRetry` = "Thử lại".
  final String? retryLabel;

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppCard.raised(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (errorMessage != null)
            InlineNotice.error(
              message: errorMessage!,
              action: retryLabel == null || onRetry == null
                  ? null
                  : AppButton.text(label: retryLabel!, onPressed: onRetry),
            )
          else if (loadingLabel != null)
            _Loading(label: loadingLabel!, progress: progress)
          else
            Text(
              translation ?? '',
              style: AppType.body.copyWith(color: colors.ink),
            ),
          if (creditLabel != null && creditLabel!.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s2),
            Text(
              creditLabel!,
              style: AppType.caption.copyWith(color: colors.ink2),
            ),
          ],
        ],
      ),
    );
  }
}

/// Đang dịch: vòng xoay nhỏ và hai vạch giữ chỗ cỡ gần bằng bản dịch, để bảng
/// tra không nhảy khi chữ hiện ra (High-fidelity 0.8, LK-01).
class _Loading extends StatelessWidget {
  const _Loading({required this.label, this.progress});

  final String label;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              width: AppSpace.s4,
              height: AppSpace.s4,
              child: CircularProgressIndicator(
                strokeWidth: AppBorder.control,
                color: colors.accent,
                value: progress,
              ),
            ),
            const SizedBox(width: AppSpace.s2),
            Expanded(
              child: Text(
                label,
                style: AppType.callout.copyWith(color: colors.ink2),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s2),
        _PlaceholderLine(widthFactor: 1, color: colors.rule),
        const SizedBox(height: AppSpace.s1),
        _PlaceholderLine(widthFactor: 0.6, color: colors.rule),
      ],
    );
  }
}

class _PlaceholderLine extends StatelessWidget {
  const _PlaceholderLine({required this.widthFactor, required this.color});

  final double widthFactor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: widthFactor,
      child: Container(
        height: AppSpace.s2 + 2,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadius.mark),
        ),
      ),
    );
  }
}

/// Gaplai Design System — dòng "đã lưu" dưới nút Lưu
///
/// Sau khi lưu: nút thành "Đã lưu" kèm dấu tích, và có dòng
/// `lookupJustSaved` = "Sẽ gặp lại từ ngày mai" màu [AppColors.ok].
class SavedHint extends StatelessWidget {
  const SavedHint({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      children: [
        Icon(AppIcons.check, size: AppSize.iconXs, color: colors.ok),
        const SizedBox(width: AppSpace.s1),
        Expanded(
          child: Text(
            message,
            style: AppType.caption.copyWith(color: colors.ok),
          ),
        ),
      ],
    );
  }
}
