import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — nhóm hàng cài đặt
///
/// Hệ thống thiết kế 0.3.1:
///
/// > Nền `surface`, bo 20; hàng cao từ 56, đệm 16 và 12; biểu tượng 24 `ink2`;
/// > giá trị `caption`; mũi tên `inkFaint`; đường kẻ 1 px giữa các hàng.
/// > Hàng xóa toàn bộ dữ liệu ở nhóm riêng, cách xa.
///
/// `inkFaint` chỉ dùng cho mũi tên trang trí, không bao giờ cho chữ.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({required this.rows, this.header, super.key});

  final List<Widget> rows;

  /// `settingsGroupRead`, `settingsGroupUi`, `settingsGroupData`,
  /// `settingsGroupInfo`.
  final String? header;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (header != null) ...[
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpace.s1,
              bottom: AppSpace.s2,
            ),
            child: AppOverline(label: header!),
          ),
        ],
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: ColoredBox(
            color: colors.surface,
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: AppBorder.hairline,
                      thickness: AppBorder.hairline,
                      color: colors.rule,
                    ),
                  rows[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Gaplai Design System — một hàng cài đặt
///
/// Giá trị hiện tại nằm bên phải mỗi hàng: "biết cài đặt đang ở đâu mà không
/// phải mở" (High-fidelity 0.8, ST-01).
///
/// Cỡ chữ lớn: giá trị xuống dòng dưới nhãn thay vì bị cắt; biểu tượng và mũi
/// tên giữ cỡ.
class SettingsRow extends StatefulWidget {
  const SettingsRow({
    required this.label,
    this.icon,
    this.value,
    this.onTap,
    this.trailing,
    this.isDanger = false,
    super.key,
  });

  final String label;
  final IconData? icon;

  /// Giá trị hiện tại, ví dụ `settingsDisplayValue(font, size)`.
  final String? value;

  final VoidCallback? onTap;

  /// Thay mũi tên bằng widget khác (công tắc ở ST-02).
  final Widget? trailing;

  /// Hàng xóa: chữ và biểu tượng màu [AppColors.danger].
  final bool isDanger;

  @override
  State<SettingsRow> createState() => _SettingsRowState();
}

class _SettingsRowState extends State<SettingsRow> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final labelColor = widget.isDanger ? colors.danger : colors.ink;
    final iconColor = widget.isDanger ? colors.danger : colors.ink2;
    // Cỡ chữ lớn: giá trị xuống dòng dưới nhãn thay vì bị cắt.
    final stacked = context.isLargeText;

    final label = Text(
      widget.label,
      style: AppType.body.copyWith(color: labelColor),
    );
    final value = widget.value == null
        ? null
        : Text(
            widget.value!,
            textAlign: stacked ? TextAlign.start : TextAlign.end,
            style: AppType.caption.copyWith(color: colors.ink2),
          );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown:
          widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp:
          widget.onTap == null ? null : (_) => setState(() => _pressed = false),
      onTapCancel:
          widget.onTap == null ? null : () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: context.motion(AppMotion.fast),
        curve: AppMotion.standard,
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.only(
          left: AppSpace.s4,
          right: AppSpace.s3,
          top: AppSpace.s2,
          bottom: AppSpace.s2,
        ),
        color: _pressed ? colors.raised : colors.surface,
        child: Row(
          children: [
            if (widget.icon != null) ...[
              Icon(widget.icon, size: AppSize.icon, color: iconColor),
              const SizedBox(width: AppSpace.s3),
            ],
            Expanded(
              child: stacked && value != null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [label, const SizedBox(height: 2), value],
                    )
                  : Row(
                      children: [
                        Flexible(child: label),
                        if (value != null) ...[
                          const SizedBox(width: AppSpace.s3),
                          Flexible(child: value),
                        ],
                      ],
                    ),
            ),
            if (widget.trailing != null)
              widget.trailing!
            else if (widget.onTap != null)
              Padding(
                padding: const EdgeInsets.only(left: AppSpace.s2),
                child: Icon(
                  AppIcons.chev,
                  size: AppSize.iconS,
                  color: colors.inkFaint,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Gaplai Design System — hàng ba cột "dữ liệu của bạn ở đâu"
///
/// High-fidelity 0.8, ST-02: "Ba hàng 'Trên máy / Gửi đi khi đồng ý / Không bao
/// giờ gửi' thay cho đoạn văn."
class InfoRow extends StatelessWidget {
  const InfoRow({
    required this.icon,
    required this.label,
    required this.body,
    super.key,
  });

  final IconData icon;

  /// `privacyOnDevice`, `privacySent`, `privacyNever`.
  final String label;

  /// `privacyOnDeviceBody`, `privacySentBody`, `privacyNeverBody`.
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: AppSize.iconS, color: colors.ink2),
          ),
          const SizedBox(width: AppSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppType.label.copyWith(color: colors.ink),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: AppType.callout.copyWith(color: colors.ink2),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
