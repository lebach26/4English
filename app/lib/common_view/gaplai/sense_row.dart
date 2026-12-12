import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — một nghĩa trong bảng tra
///
/// Hệ thống thiết kế 0.3.1, thành phần gốc `LookupSheet`, phần "Nghĩa":
///
/// > Nhóm theo từ loại (`overline`); mỗi nghĩa là một hàng radio cao từ 48,
/// > đệm 12; nghĩa đã chọn có chấm đặc 18 và nền `raised`; ví dụ `readExample`
/// > nghiêng.
///
/// "Nghĩa đã chọn có chấm đặc" là cách đáp ứng yêu cầu không chỉ dựa vào màu.
class SenseRow extends StatelessWidget {
  const SenseRow({
    required this.gloss,
    required this.isSelected,
    required this.onTap,
    this.example,
    super.key,
  });

  /// Nghĩa tiếng Việt — [AppType.body].
  final String gloss;

  final bool isSelected;
  final VoidCallback onTap;

  /// Ví dụ in nghiêng bằng phông đọc ([AppType.readExample]).
  final String? example;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: isSelected,
      child: AppTapTarget(
        onTap: onTap,
        scaleOnPress: false,
        child: AnimatedContainer(
          duration: context.motion(AppMotion.fast),
          curve: AppMotion.standard,
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: AppSize.touchMin),
          padding: const EdgeInsets.all(AppSpace.s3),
          decoration: BoxDecoration(
            color: isSelected ? colors.raised : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.inner),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _RadioDot(isSelected: isSelected),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      gloss,
                      style: AppType.body.copyWith(color: colors.ink),
                    ),
                    if (example != null) ...[
                      const SizedBox(height: AppSpace.s1),
                      Text(
                        example!,
                        style:
                            AppType.readExample.copyWith(color: colors.ink2),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Chấm chọn 18: đặc khi chọn, viền khi chưa chọn.
class _RadioDot extends StatelessWidget {
  const _RadioDot({required this.isSelected});

  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: AppSize.iconS,
      height: AppSize.iconS,
      margin: const EdgeInsets.only(top: 2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isSelected ? colors.accent : Colors.transparent,
        border: Border.all(
          color: isSelected ? colors.accent : colors.rule,
          width: AppBorder.control,
        ),
      ),
      child: isSelected
          ? Icon(AppIcons.check, size: 11, color: colors.onAccent)
          : null,
    );
  }
}

/// Gaplai Design System — hàng lựa chọn một trong nhiều (tấm trượt nhỏ)
///
/// Dùng ở: menu Kiểu thẻ của Gặp lại (RV-01), chọn cách Mở bài nhanh (ST-01),
/// chọn kiểu chữ và nền ở Hiển thị (RD-03).
///
/// Mỗi lựa chọn có dòng nói hệ quả; chạm là đổi ngay và đóng tấm, không cần
/// nút Lưu.
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.description,
    super.key,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  /// `quickOpenFabDesc`, `quickOpenFieldDesc`…
  final String? description;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: isSelected,
      child: AppTapTarget(
        onTap: onTap,
        scaleOnPress: false,
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _RadioDot(isSelected: isSelected),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppType.body.copyWith(color: colors.ink),
                    ),
                    if (description != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        description!,
                        style: AppType.caption.copyWith(color: colors.ink2),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gaplai Design System — hàng trong menu ⋯
///
/// Menu của thẻ Đọc tiếp (HM-01) và của Lịch sử (HS-01): mỗi mục một hàng, có
/// thể kèm dòng phụ; mục xóa dùng chữ [AppColors.danger].
class MenuRow extends StatelessWidget {
  const MenuRow({
    required this.label,
    required this.onTap,
    this.icon,
    this.hint,
    this.isDanger = false,
    super.key,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  /// Dòng phụ, ví dụ `continueMenuDismissHint`, `historyClearAllHint`.
  final String? hint;

  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = isDanger ? colors.danger : colors.ink;

    return AppTapTarget(
      onTap: onTap,
      scaleOnPress: false,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(icon, size: AppSize.iconS, color: color),
              ),
              const SizedBox(width: AppSpace.s3),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppType.body.copyWith(color: color)),
                  if (hint != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      hint!,
                      style: AppType.caption.copyWith(color: colors.ink2),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
