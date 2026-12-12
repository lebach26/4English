import 'package:flutter/material.dart';
import 'package:resources/resources.dart';

import '../../app.dart';

/// DL-01 · Xóa toàn bộ dữ liệu (hộp thoại hai bước)
///
/// High-fidelity 0.8, DL-01 bước 1:
///
/// > Biểu tượng cảnh báo màu đỏ sẫm trong ô nền xám. Liệt kê đúng những gì sẽ
/// > mất, kèm số lượng thật. Nói thẳng không hoàn tác được và cách phòng. Ba
/// > lựa chọn: xuất trước, tiếp tục (nền đỏ sẫm), hủy.
class WipeDataDialogStep1 extends StatelessWidget {
  const WipeDataDialogStep1({
    required this.vocabCount,
    required this.historyCount,
    required this.onContinue,
    required this.onExportFirst,
    super.key,
  });

  final int vocabCount;
  final int historyCount;
  final VoidCallback onContinue;

  /// "Xuất sổ từ trước" — mở bảng chia sẻ với tệp CSV (YC-6.10).
  final VoidCallback onExportFirst;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppDialog(
      badge: const DialogBadge(
        icon: AppIcons.alert,
        tone: DialogBadgeTone.danger,
      ),
      stepLabel: S.current.wipeStep(1),
      title: S.current.wipeTitle,
      content: [
        Text(
          S.current.wipeIntro,
          style: AppType.bodyS.copyWith(color: colors.ink2),
        ),
        const SizedBox(height: AppSpace.s3),
        _WipeItem(label: S.current.wipeItemVocab(vocabCount)),
        _WipeItem(label: S.current.wipeItemHistory(historyCount)),
        _WipeItem(label: S.current.wipeItemLookups),
        const SizedBox(height: AppSpace.s3),
        // Lựa chọn gửi sự kiện giữ nguyên nên nói ra ở đây.
        Text(
          S.current.wipeKeepsConsent,
          style: AppType.caption.copyWith(color: colors.ink2),
        ),
        const SizedBox(height: AppSpace.s2),
        Text(
          S.current.wipeNoUndo,
          style: AppType.label.copyWith(color: colors.danger),
        ),
        const SizedBox(height: AppSpace.s1),
        Text(
          S.current.wipeExportHint,
          style: AppType.caption.copyWith(color: colors.ink2),
        ),
      ],
      actions: [
        AppButton.secondary(
          label: S.current.wipeExportFirst,
          onPressed: onExportFirst,
          isExpanded: true,
        ),
        AppButton(
          label: S.current.wipeContinue,
          variant: AppButtonVariant.dangerFilled,
          onPressed: onContinue,
          isExpanded: true,
        ),
        AppButton.neutral(
          label: S.current.commonCancel,
          onPressed: () => Navigator.of(context).pop(),
          isExpanded: true,
        ),
      ],
    );
  }
}

/// DL-01 bước 2:
///
/// > Một câu hỏi ngắn, không lặp lại danh sách của bước 1. Hủy và Xóa toàn bộ
/// > cùng cỡ; nút xóa nền đỏ sẫm. KHÔNG nút nào được chọn sẵn.
class WipeDataDialogStep2 extends StatelessWidget {
  const WipeDataDialogStep2({required this.onConfirm, super.key});

  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppDialog(
      stepLabel: S.current.wipeStep(2),
      title: S.current.wipeConfirmTitle,
      content: [
        Text(
          S.current.wipeConfirmBody,
          style: AppType.bodyS.copyWith(color: colors.ink2),
        ),
      ],
      // Hủy bên trái, Xóa toàn bộ bên phải, cùng cỡ — như high-fidelity 0.8
      // (một trong 8 chi tiết chờ ghi thành quyết định, Đánh giá lần 3).
      // Cỡ chữ từ 1,5 thì xếp dọc. Không nút nào được chọn sẵn.
      actions: [
        AppButtonBar(
          secondary: AppButton.neutral(
            label: S.current.commonCancel,
            onPressed: () => Navigator.of(context).pop(),
            isExpanded: true,
          ),
          primary: AppButton(
            label: S.current.wipeConfirm,
            variant: AppButtonVariant.dangerFilled,
            onPressed: onConfirm,
            isExpanded: true,
          ),
        ),
      ],
    );
  }
}

class _WipeItem extends StatelessWidget {
  const _WipeItem({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s1),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(AppIcons.trash, size: AppSize.iconXs, color: colors.ink2),
          ),
          const SizedBox(width: AppSpace.s2),
          Expanded(
            child: Text(
              label,
              style: AppType.callout.copyWith(color: colors.ink),
            ),
          ),
        ],
      ),
    );
  }
}
