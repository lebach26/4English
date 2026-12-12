import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — hộp thoại
///
/// Dùng ở LK-03 (tải bộ dịch câu) và DL-01 (xóa toàn bộ dữ liệu, hai bước).
/// Bo [AppRadius.large] 24, nền [AppColors.bg], độ nổi e2.
///
/// Hai nút cùng cỡ; từ hệ số cỡ chữ 1,5 thì xếp dọc. Không nút nào được chọn
/// sẵn ở bước xác nhận xóa (DL-01 bước 2).
class AppDialog extends StatelessWidget {
  const AppDialog({
    required this.title,
    required this.content,
    required this.actions,
    this.badge,
    this.stepLabel,
    super.key,
  });

  /// `dlTitle`, `wipeTitle`, `wipeConfirmTitle`.
  final String title;

  final List<Widget> content;

  /// Nút theo thứ tự nhìn; xếp dọc khi chữ lớn.
  final List<Widget> actions;

  /// Ô biểu tượng ở đầu hộp thoại: nền nhạt, biểu tượng nói rõ đây là việc cần
  /// quyết (LK-03) hay cảnh báo (DL-01).
  final Widget? badge;

  /// `wipeStep(step)` = "Bước N trên 2".
  final String? stepLabel;

  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool barrierDismissible = true,
  }) {
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierColor: context.colors.scrimStrong,
      builder: builder,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Dialog(
      backgroundColor: colors.bg,
      insetPadding: const EdgeInsets.all(AppSpace.s6),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.large)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (badge != null) ...[
              badge!,
              const SizedBox(height: AppSpace.s3),
            ],
            if (stepLabel != null) ...[
              Text(
                stepLabel!,
                style: AppType.caption.copyWith(color: colors.ink2),
              ),
              const SizedBox(height: AppSpace.s1),
            ],
            Semantics(
              header: true,
              child: Text(
                title,
                style: AppType.title.copyWith(color: colors.ink),
              ),
            ),
            const SizedBox(height: AppSpace.s3),
            ...content,
            const SizedBox(height: AppSpace.s5),
            // Hộp thoại của Bản 0 luôn xếp nút dọc: LK-03 có 2 nút, DL-01 bước 1
            // có 3 nút, nên xếp dọc là cách duy nhất không cắt chữ ở mọi cỡ.
            Column(
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpace.s2),
                  actions[i],
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Ô biểu tượng ở đầu hộp thoại.
///
/// LK-03: "Biểu tượng tải trong ô hồng nhạt: rõ là một việc cần quyết, không
/// phải lỗi." DL-01: "Biểu tượng cảnh báo màu đỏ sẫm trong ô nền xám."
class DialogBadge extends StatelessWidget {
  const DialogBadge({
    required this.icon,
    this.tone = DialogBadgeTone.accent,
    super.key,
  });

  final IconData icon;
  final DialogBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isAccent = tone == DialogBadgeTone.accent;

    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isAccent ? colors.accentSoft : colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.inner),
      ),
      child: Icon(
        icon,
        size: AppSize.icon,
        color: isAccent ? colors.accent : colors.danger,
      ),
    );
  }
}

enum DialogBadgeTone { accent, danger }

/// Gaplai Design System — hàng hai cột nhãn · giá trị
///
/// LK-03: "Hai dòng số liệu để quyết nhanh" (`dlSizeLabel`/`dlSizeValue`,
/// `dlNetworkLabel`/`dlNetworkMobile`).
class DialogDataRow extends StatelessWidget {
  const DialogDataRow({required this.label, required this.value, super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppType.callout.copyWith(color: colors.ink2),
            ),
          ),
          Text(value, style: AppType.label.copyWith(color: colors.ink)),
        ],
      ),
    );
  }
}
