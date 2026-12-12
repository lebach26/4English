import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — viên chữ (từ đã lưu)
///
/// Hệ thống thiết kế 0.3.1: cao 32, viền 1,5 [AppColors.hlLine], nền
/// [AppColors.hl], bo tròn, chữ 14/500.
///
/// Dùng ở: khối Gặp lại trên Hôm nay (KHÔNG chạm được), khối Xong bài và Chi
/// tiết bài (chạm được, mở chi tiết mục từ), màn kết thúc lượt Gặp lại.
class AppWordChip extends StatelessWidget {
  const AppWordChip({
    required this.label,
    this.onTap,
    this.semanticsLabel,
    super.key,
  });

  final String label;

  /// `null` = viên chỉ để xem (Hôm nay).
  final VoidCallback? onTap;

  /// Trình đọc màn hình: "{word}, đã lưu" (`srSavedChip`).
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final chip = Container(
      // Không dùng `alignment`: Container có alignment nở ra bằng
      // `constraints.biggest` nên viên chữ sẽ rộng hết khoảng trống.
      constraints: const BoxConstraints(minHeight: 32, maxWidth: 240),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s3,
        vertical: AppSpace.s1,
      ),
      decoration: BoxDecoration(
        color: colors.hl,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: colors.hlLine, width: AppBorder.control),
      ),
      // `Center` với hai hệ số 1 vừa căn giữa chữ trong chiều cao tối thiểu,
      // vừa co chiều rộng theo chữ. Đừng quay lại `alignment` của Container:
      // nó nở ra bằng `constraints.biggest` nên viên rộng hết khoảng trống.
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppType.callout.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );

    if (onTap == null) {
      return Semantics(label: semanticsLabel, child: chip);
    }

    return AppTapTarget(
      onTap: onTap,
      semanticsLabel: semanticsLabel,
      child: chip,
    );
  }
}

/// Gaplai Design System — viên thông tin
///
/// Nền [AppColors.surface], chữ 13, bo tròn. Không chạm được.
///
/// Dùng ở: "hesitate · gặp lại ngày mai" (RV-02), hai viên ở Chi tiết mục từ,
/// viên "Ngoại tuyến" (xem [OfflineChip]).
class AppInfoChip extends StatelessWidget {
  const AppInfoChip({
    required this.label,
    this.icon,
    this.foregroundColor,
    this.backgroundColor,
    super.key,
  });

  final String label;
  final IconData? icon;
  final Color? foregroundColor;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fg = foregroundColor ?? colors.ink2;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s3,
        vertical: AppSpace.s1,
      ),
      decoration: BoxDecoration(
        color: backgroundColor ?? colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: AppSize.iconXs, color: fg),
            const SizedBox(width: AppSpace.s1),
          ],
          Text(label, style: AppType.caption.copyWith(color: fg)),
        ],
      ),
    );
  }
}

/// Gaplai Design System — viên bộ lọc
///
/// Cao 36, bo tròn, nền [AppColors.surface]; khi chọn thì nền
/// [AppColors.ink], chữ [AppColors.bg]. Không kèm số (YC-10.5).
///
/// Dùng ở: Lịch sử (Tất cả / Đang đọc / Đã đọc xong).
class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppTapTarget(
      onTap: onTap,
      semanticsSelected: isSelected,
      child: AnimatedContainer(
        duration: context.motion(AppMotion.fast),
        curve: AppMotion.standard,
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: isSelected ? colors.ink : colors.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            label,
            style: AppType.callout.copyWith(
              color: isSelected ? colors.bg : colors.ink,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

/// Gaplai Design System — viên chọn từ
///
/// Nền [AppColors.surface]; khi chọn thì nền [AppColors.accentSoft], viền 1,5
/// [AppColors.accent], chữ accent/600. Từ đã lưu có nền [AppColors.hl].
///
/// Dùng ở: chế độ chọn từ bằng trình đọc màn hình (LK-01) và hộp tra nổi trên
/// ứng dụng khác (LK-02). Viên cao 40, cách nhau 8, vùng chạm 48.
class AppChoiceChip extends StatelessWidget {
  const AppChoiceChip({
    required this.label,
    required this.onTap,
    this.isSelected = false,
    this.isSaved = false,
    this.tag,
    this.semanticsLabel,
    super.key,
  });

  final String label;
  final VoidCallback onTap;
  final bool isSelected;

  /// Từ đã lưu: nền dấu tô, trình đọc màn hình đọc "…, đã lưu".
  final bool isSaved;

  /// Nhãn nhỏ sau chữ, ví dụ "cụm".
  final String? tag;

  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final background = isSelected
        ? colors.accentSoft
        : isSaved
            ? colors.hl
            : colors.surface;

    return AppTapTarget(
      onTap: onTap,
      semanticsLabel: semanticsLabel,
      semanticsSelected: isSelected,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSize.buttonSm),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s3,
          vertical: AppSpace.s1,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: isSelected
              ? Border.all(color: colors.accent, width: AppBorder.control)
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 240),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.callout.copyWith(
                  color: isSelected ? colors.accent : colors.ink,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            if (tag != null) ...[
              const SizedBox(width: AppSpace.s1),
              Text(
                tag!,
                style: AppType.caption.copyWith(color: colors.ink2),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Gaplai Design System — nhãn nhỏ sau tiêu đề hàng
///
/// Dùng cho nhãn "cụm" của [VocabRow] (`vocabPhraseTag`) và nhãn giấy phép ở
/// ST-03.
class AppTag extends StatelessWidget {
  const AppTag({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s2,
        vertical: 1,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.mark),
      ),
      child: Text(
        label,
        style: AppType.caption.copyWith(color: colors.ink2),
      ),
    );
  }
}
