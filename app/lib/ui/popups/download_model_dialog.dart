import 'package:flutter/material.dart';
import 'package:resources/resources.dart';

import '../../app.dart';

/// LK-03 · Tải bộ dịch câu (hộp thoại)
///
/// High-fidelity 0.8, LK-03:
///
/// > Biểu tượng tải trong ô hồng nhạt: rõ là một việc cần quyết, không phải
/// > lỗi. Lợi ích trước (chạy trên máy, riêng tư), chi phí sau. Hai dòng số
/// > liệu để quyết nhanh. Chỉ hỏi khi đang dùng dữ liệu di động; có Wi-Fi thì
/// > tải nền (YC-3.3).
class DownloadModelDialog extends StatelessWidget {
  const DownloadModelDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppDialog(
      badge: const DialogBadge(icon: AppIcons.download),
      title: S.current.dlTitle,
      content: [
        Text(
          S.current.dlBody,
          style: AppType.bodyS.copyWith(color: colors.ink2),
        ),
        const SizedBox(height: AppSpace.s4),
        DialogDataRow(
          label: S.current.dlSizeLabel,
          value: S.current.dlSizeValue(30),
        ),
        DialogDataRow(
          label: S.current.dlNetworkLabel,
          value: S.current.dlNetworkMobile,
        ),
        const SizedBox(height: AppSpace.s2),
        Text(
          S.current.dlWifiNote,
          style: AppType.caption.copyWith(color: colors.ink2),
        ),
      ],
      actions: [
        AppButton.primary(
          label: S.current.dlNow(S.current.dlNetworkMobile),
          onPressed: () => Navigator.of(context).pop(true),
          isExpanded: true,
        ),
        AppButton.neutral(
          label: S.current.commonLater,
          onPressed: () => Navigator.of(context).pop(false),
          isExpanded: true,
        ),
      ],
    );
  }
}
