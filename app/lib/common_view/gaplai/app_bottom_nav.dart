import 'package:flutter/material.dart';

import '../../app.dart';

/// Một tab của thanh dưới.
@immutable
class AppNavItem {
  const AppNavItem({required this.icon, required this.label});

  final IconData icon;

  /// `navToday`, `navVocab`, `navHistory`.
  final String label;
}

/// Gaplai Design System — thanh dưới ba tab
///
/// Hệ thống thiết kế 0.3.1: cao 58 ([AppSize.nav]) cộng phần dưới của vùng an
/// toàn; biểu tượng 24; nhãn [AppType.tab] 12/500, tab đang chọn dùng màu
/// [AppColors.accent] và chữ đậm hơn; tab chưa chọn dùng [AppColors.ink2].
///
/// Bản 0 chỉ có ba tab: Hôm nay, Sổ từ, Lịch sử. KHÔNG có tab Cài đặt — vào
/// Cài đặt qua nút bánh răng ở đầu màn Hôm nay.
///
/// Nhãn tăng tối đa 1,3 lần ([AppTextScaler.navLabelMax]); thanh cao lên theo
/// chữ. Đổi tab: nội dung mờ dần 150 ms ([AppMotion.tab]).
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    required this.items,
    required this.currentIndex,
    required this.onTap,
    required this.semanticsLabel,
    super.key,
  });

  final List<AppNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  /// `navA11y` = "Điều hướng chính".
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      container: true,
      label: semanticsLabel,
      explicitChildNodes: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.bg,
          border: Border(
            top: BorderSide(color: colors.rule, width: AppBorder.hairline),
          ),
        ),
        child: SafeArea(
          top: false,
          child: MediaQuery(
            // Nhãn thanh dưới có trần riêng 1,3.
            data: MediaQuery.of(context)
                .copyWith(textScaler: AppNavTextScaler.of(context)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSize.nav),
              child: Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: _NavTab(
                        item: items[i],
                        isSelected: i == currentIndex,
                        onTap: () => onTap(i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  final AppNavItem item;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = isSelected ? colors.accent : colors.ink2;

    return AppTapTarget(
      onTap: onTap,
      scaleOnPress: false,
      semanticsSelected: isSelected,
      child: Padding(
        // Đệm 4: nội dung tự nhiên 52 < 58 nên thanh đúng 58 theo
        // [AppSize.nav]; khi cỡ chữ tăng thì nội dung vượt 58 và thanh cao
        // lên theo chữ, đúng quy tắc cỡ chữ lớn.
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s1),
        child: Column(
          // `MainAxisSize.min` là bắt buộc: thanh dưới được cấp ràng buộc lỏng
          // cao tới cả màn hình, Column mặc định `max` sẽ nở ra bằng đó và
          // đẩy nội dung màn xuống 0 px.
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(item.icon, size: AppSize.icon, color: color),
            const SizedBox(height: AppSpace.s1),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppType.tab.copyWith(
                color: color,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
