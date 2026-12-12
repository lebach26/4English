import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — thanh trên
///
/// Hệ thống thiết kế 0.3.1: cao 48 ([AppSize.topbar]) — con số này chốt lại
/// chỗ lệch giữa high-fidelity (46) và prototype (52).
///
/// Dùng ở khuôn B (màn đẩy vào), khuôn C (chế độ đọc) và khuôn D (Gặp lại).
/// Cỡ chữ lớn: thanh cao lên theo chữ; tiêu đề một dòng, cắt bằng "…".
class AppTopBar extends StatelessWidget {
  const AppTopBar({
    this.leading,
    this.title,
    this.titleWidget,
    this.actions = const [],
    this.centerTitle = true,
    super.key,
  });

  /// Thường là [AppIconButton] với [AppIcons.back] hoặc [AppIcons.x].
  final Widget? leading;

  final String? title;

  /// Dùng khi tiêu đề không chỉ là chữ (ví dụ "Còn N từ" có live region).
  final Widget? titleWidget;

  final List<Widget> actions;

  final bool centerTitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSize.topbar),
      child: Row(
        children: [
          SizedBox(
            width: AppSize.touchMin,
            child: leading == null
                ? null
                : Align(alignment: Alignment.centerLeft, child: leading),
          ),
          Expanded(
            child: titleWidget ??
                (title == null
                    ? const SizedBox.shrink()
                    : Text(
                        title!,
                        textAlign:
                            centerTitle ? TextAlign.center : TextAlign.start,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.titleS.copyWith(color: colors.ink),
                      )),
          ),
          if (actions.isEmpty)
            const SizedBox(width: AppSize.touchMin)
          else
            Row(mainAxisSize: MainAxisSize.min, children: actions),
        ],
      ),
    );
  }
}

/// Gaplai Design System — tiêu đề màn của khuôn A
///
/// [AppType.display] 30/700 căn trái, cùng kiểu cho cả ba tab và màn Cài đặt.
/// Cỡ chữ lớn: xuống dòng tự do, khoảng trên giữ nguyên.
class AppScreenTitle extends StatelessWidget {
  const AppScreenTitle({
    required this.title,
    this.subtitle,
    this.subtitleTrailing,
    this.action,
    super.key,
  });

  /// `homeTitle`, `vocabTitle`, `historyTitle`, `settingsTitle`.
  final String title;

  /// Dòng ngày ở Hôm nay (`homeDateWelcomeBack`) hoặc số mục ở Sổ từ
  /// (`vocabCount`).
  final String? subtitle;

  /// Viên "Ngoại tuyến" đặt cạnh dòng ngày.
  final Widget? subtitleTrailing;

  /// Nút bánh răng ở Hôm nay, kính lúp + ⋯ ở Lịch sử.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppType.display.copyWith(color: colors.ink)),
              if (subtitle != null) ...[
                const SizedBox(height: AppSpace.s1),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        subtitle!,
                        style: AppType.caption.copyWith(color: colors.ink2),
                      ),
                    ),
                    if (subtitleTrailing != null) ...[
                      const SizedBox(width: AppSpace.s2),
                      subtitleTrailing!,
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
        if (action != null) action!,
      ],
    );
  }
}
