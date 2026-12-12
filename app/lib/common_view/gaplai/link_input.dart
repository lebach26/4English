import 'package:flutter/material.dart';

import '../../app.dart';

/// Trạng thái ô dán link — Hệ thống thiết kế 0.3.1, thành phần gốc `LinkInput`.
enum LinkInputState {
  /// Viền 1,5 [AppColors.rule], nút chữ "Dán".
  empty,

  /// Viền [AppColors.accent], nút chữ "Mở".
  filled,

  /// Viền [AppColors.danger], nút chữ "Xóa", dòng lỗi ngay dưới ô.
  error,
}

/// Gaplai Design System — ô dán link
///
/// Hệ thống thiết kế 0.3.1:
///
/// > Cao 52, bo `control` 12, viền 1,5 `rule`, biểu tượng link 18; nút chữ Dán.
/// > Trên iOS, Dán kích hoạt hỏi quyền của hệ thống.
///
/// Mất mạng cũng báo tại đây, KHÔNG chuyển màn (`linkErrorOffline`).
/// Dùng ở: LN-01 (tấm trượt Mở bài) và HM-01 khi người dùng chọn "Ô dán link
/// trên Hôm nay" ở Cài đặt.
class LinkInput extends StatelessWidget {
  const LinkInput({
    required this.placeholder,
    required this.semanticsLabel,
    required this.actionLabel,
    required this.onAction,
    this.controller,
    this.state = LinkInputState.empty,
    this.errorMessage,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  /// Phím "Đi" của bàn phím — mở link như bấm nút Mở.
  final ValueChanged<String>? onSubmitted;

  /// `linkPlaceholder`.
  final String placeholder;

  /// `linkFieldA11y`.
  final String semanticsLabel;

  /// `linkPaste` / `linkOpen` / `linkClear` tuỳ [state].
  final String actionLabel;

  final VoidCallback onAction;

  final TextEditingController? controller;
  final LinkInputState state;

  /// `linkErrorInvalid`, `linkErrorUnsupported`, `linkErrorOffline`,
  /// `shareNoLink`.
  final String? errorMessage;

  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final Color borderColor;
    switch (state) {
      case LinkInputState.empty:
        borderColor = colors.rule;
      case LinkInputState.filled:
        borderColor = colors.accent;
      case LinkInputState.error:
        borderColor = colors.danger;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: AppSize.field,
          padding: const EdgeInsets.only(left: AppSpace.s3, right: AppSpace.s2),
          decoration: BoxDecoration(
            color: colors.bg,
            borderRadius: BorderRadius.circular(AppRadius.control),
            border: Border.all(color: borderColor, width: AppBorder.control),
          ),
          child: Row(
            children: [
              Icon(AppIcons.link, size: AppSize.iconS, color: colors.ink2),
              const SizedBox(width: AppSpace.s2),
              Expanded(
                child: Semantics(
                  textField: true,
                  label: semanticsLabel,
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    onChanged: onChanged,
                    onSubmitted: onSubmitted,
                    autocorrect: false,
                    enableSuggestions: false,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.go,
                    maxLines: 1,
                    style: AppType.bodyS.copyWith(color: colors.ink),
                    cursorColor: colors.accent,
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      hintText: placeholder,
                      hintStyle: AppType.bodyS.copyWith(color: colors.ink2),
                    ),
                  ),
                ),
              ),
              AppButton.text(label: actionLabel, onPressed: onAction),
            ],
          ),
        ),
        if (state == LinkInputState.error && errorMessage != null) ...[
          const SizedBox(height: AppSpace.s2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s1),
            child: InlineNotice.error(message: errorMessage!),
          ),
        ],
      ],
    );
  }
}

/// Gaplai Design System — gợi ý link vừa sao chép
///
/// Hệ thống thiết kế 0.3.1:
///
/// > Dưới ô: khối `accentSoft` bo 12 "Link vừa sao chép" kèm tên miền và nút
/// > Mở; chỉ khi link chưa từng mở (YC-1.4).
///
/// Ẩn đi khi ô đang có lỗi, để màn không rối.
class ClipboardSuggestion extends StatelessWidget {
  const ClipboardSuggestion({
    required this.label,
    required this.domain,
    required this.openLabel,
    required this.onOpen,
    super.key,
  });

  /// `clipboardLabel` = "Link vừa sao chép".
  final String label;

  final String domain;

  /// `linkOpen` = "Mở".
  final String openLabel;

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.only(left: AppSpace.s3, right: AppSpace.s2),
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(label, style: AppType.caption.copyWith(color: colors.ink2)),
                Text(
                  domain,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.bodyS.copyWith(color: colors.ink),
                ),
              ],
            ),
          ),
          AppButton.text(label: openLabel, onPressed: onOpen),
        ],
      ),
    );
  }
}

/// Gaplai Design System — ô tìm kiếm
///
/// High-fidelity 0.8, VB-01: "Ô tìm nền xám, không viền: nhẹ hơn ô nhập liệu."
/// Khi đang gõ thì có viền màu nhấn và nút xóa nhanh.
class AppSearchField extends StatelessWidget {
  const AppSearchField({
    required this.hintText,
    this.controller,
    this.focusNode,
    this.onChanged,
    this.onClear,
    this.clearSemanticsLabel,
    this.isActive = false,
    super.key,
  });

  /// `vocabSearch` hoặc `historySearchA11y`.
  final String hintText;

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;

  /// Nhãn trình đọc màn hình của nút xóa nhanh — lấy từ Bảng chữ (`linkClear`).
  final String? clearSemanticsLabel;

  /// Đang gõ: viền accent + nút xóa.
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      height: AppSize.buttonSm + AppSpace.s1,
      padding: const EdgeInsets.only(left: AppSpace.s3, right: AppSpace.s1),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: isActive
            ? Border.all(color: colors.accent, width: AppBorder.control)
            : null,
      ),
      child: Row(
        children: [
          Icon(AppIcons.search, size: AppSize.iconS, color: colors.ink2),
          const SizedBox(width: AppSpace.s2),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              onChanged: onChanged,
              maxLines: 1,
              style: AppType.bodyS.copyWith(color: colors.ink),
              cursorColor: colors.accent,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: hintText,
                hintStyle: AppType.bodyS.copyWith(color: colors.ink2),
              ),
            ),
          ),
          if (isActive && onClear != null)
            AppIconButton(
              icon: AppIcons.x,
              size: AppSize.iconS,
              color: colors.ink2,
              onTap: onClear,
              semanticsLabel: clearSemanticsLabel ?? '',
            ),
        ],
      ),
    );
  }
}
