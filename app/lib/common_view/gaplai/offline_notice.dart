import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — viên "Ngoại tuyến"
///
/// Hệ thống thiết kế 0.3.1, thành phần gốc `OfflineNotice`, dạng thứ nhất:
///
/// > Viên nhỏ "Ngoại tuyến" cạnh dòng ngày ở Hôm nay, chỉ để biết.
///
/// Không chặn gì. Màn đọc bài đã lưu tạm và Gặp lại KHÔNG BAO GIỜ hiện thông
/// báo mất mạng (NFR-5).
class OfflineChip extends StatelessWidget {
  const OfflineChip({required this.label, super.key});

  /// `commonOffline` = "Ngoại tuyến".
  final String label;

  @override
  Widget build(BuildContext context) {
    return AppInfoChip(label: label, icon: AppIcons.wifi);
  }
}

/// Gaplai Design System — dòng báo tại chỗ
///
/// Dạng thứ hai của `OfflineNotice`:
///
/// > Dòng báo ngay đúng chỗ có việc bị chặn (ô dán link, bảng tra khi dịch, mở
/// > bài chưa lưu tạm), nói việc gì không làm được và việc gì vẫn làm được.
///
/// Lỗi luôn có chữ VÀ biểu tượng (yêu cầu "Không chỉ dựa vào màu").
class InlineNotice extends StatelessWidget {
  const InlineNotice({
    required this.message,
    this.icon = AppIcons.alert,
    this.tone = InlineNoticeTone.danger,
    this.action,
    super.key,
  });

  /// Lỗi màu đỏ sẫm: `linkErrorInvalid`, `lookupTranslateError`…
  const InlineNotice.error({
    required this.message,
    this.icon = AppIcons.alert,
    this.action,
    super.key,
  }) : tone = InlineNoticeTone.danger;

  /// Thông tin trung tính: `imageOffline`, `embedHidden`…
  const InlineNotice.info({
    required this.message,
    this.icon = AppIcons.info,
    this.action,
    super.key,
  }) : tone = InlineNoticeTone.neutral;

  final String message;
  final IconData icon;
  final InlineNoticeTone tone;

  /// Nút chữ đi kèm, ví dụ "Thử lại" ngay trong khung bản dịch.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color =
        tone == InlineNoticeTone.danger ? colors.danger : colors.ink2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(icon, size: AppSize.iconXs, color: color),
            ),
            const SizedBox(width: AppSpace.s1 + 2),
            Expanded(
              child: Text(
                message,
                style: AppType.caption.copyWith(color: color),
              ),
            ),
          ],
        ),
        if (action != null) action!,
      ],
    );
  }
}

enum InlineNoticeTone { danger, neutral }

/// Gaplai Design System — dải thông báo đóng được
///
/// Dùng ở RD-02 (`originalBanner`): "Dải thông báo nói rõ hạn chế, đóng được."
class DismissibleBanner extends StatelessWidget {
  const DismissibleBanner({
    required this.message,
    required this.onClose,
    required this.closeSemanticsLabel,
    super.key,
  });

  final String message;
  final VoidCallback onClose;

  /// `originalBannerCloseA11y`.
  final String closeSemanticsLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.only(
        left: AppSpace.s4,
        top: AppSpace.s3,
        bottom: AppSpace.s3,
      ),
      color: colors.surface,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(AppIcons.info, size: AppSize.iconS, color: colors.ink2),
          ),
          const SizedBox(width: AppSpace.s2),
          Expanded(
            child: Text(
              message,
              style: AppType.caption.copyWith(color: colors.ink2),
            ),
          ),
          AppIconButton(
            icon: AppIcons.x,
            size: AppSize.iconS,
            color: colors.ink2,
            onTap: onClose,
            semanticsLabel: closeSemanticsLabel,
          ),
        ],
      ),
    );
  }
}
