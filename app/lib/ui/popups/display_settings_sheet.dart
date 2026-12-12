import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:resources/resources.dart';

import '../../app.dart';

/// RD-03 · Hiển thị (tấm trượt từ nút Aa trong màn đọc)
///
/// High-fidelity 0.8, RD-03:
///
/// > Thanh trượt sáu nấc 16–24; bài phía trên đổi ngay khi kéo. Hai thẻ "Aa"
/// > vẽ bằng chính phông chữ: chọn bằng mắt. Bốn ô tròn màu nền; "Theo máy"
/// > theo chế độ sáng, tối của hệ thống.
///
/// Mỗi thay đổi ghi ngay vào Cài đặt; màn đọc lắng nghe nên bài đổi ngay
/// (YC-1.11). Không có nút Lưu.
///
/// Phần điều khiển nằm ở [DisplayControls] để dùng chung với màn Hiển thị mở
/// từ Cài đặt (ST-01 → màn Hiển thị), nơi không có bài thật phía sau nên phải
/// kèm khung bài mẫu để xem trước.
class DisplaySettingsSheet extends StatelessWidget {
  const DisplaySettingsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      title: S.current.displayTitle,
      titleAction: AppButton.text(
        label: S.current.displayDone,
        onPressed: () => Navigator.of(context).pop(),
      ),
      child: const DisplayControls(),
    );
  }
}

/// Gaplai Design System — điều khiển hiển thị bài đọc
///
/// Dùng chung giữa tấm trượt RD-03 (trong màn đọc) và màn Hiển thị (mở từ
/// Cài đặt). Mỗi thay đổi ghi ngay vào [SettingsRepository]; nơi nào đang
/// hiển thị bài (màn đọc, hoặc khung bài mẫu của màn Hiển thị) sẽ đổi theo.
class DisplayControls extends StatefulWidget {
  const DisplayControls({super.key});

  @override
  State<DisplayControls> createState() => _DisplayControlsState();
}

class _DisplayControlsState extends State<DisplayControls> {
  /// Sáu nấc: 16, 18, 19, 20, 22, 24 — người dùng chỉnh riêng cỡ chữ bài đọc,
  /// không theo hệ số cỡ chữ hệ thống.
  static const _sizes = ReaderDisplay.fontSizes;

  final _settings = GetIt.instance.get<SettingsRepository>();
  late ReaderDisplay _display = _settings.current.display;
  StreamSubscription<AppSettings>? _sub;

  int get _sizeIndex {
    final index = _sizes.indexOf(_display.fontSize);

    return index < 0 ? 1 : index;
  }

  @override
  void initState() {
    super.initState();
    _sub = _settings.watch().listen((s) {
      if (mounted) {
        setState(() => _display = s.display);
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _update(ReaderDisplay display) {
    setState(() => _display = display);
    _settings.update((s) => s.copyWith(display: display));
  }

  void _setSize(int index) =>
      _update(_display.copyWith(fontSize: _sizes[index]));

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          S.current.displayFontSize(_sizes[_sizeIndex].round()),
          style: AppType.label.copyWith(color: colors.ink),
        ),
        Row(
          children: [
            AppIconButton(
              icon: AppIcons.aa,
              size: AppSize.iconS,
              color: colors.ink2,
              onTap: _sizeIndex == 0 ? null : () => _setSize(_sizeIndex - 1),
              semanticsLabel: S.current.displaySmallerA11y,
            ),
            Expanded(
              child: Slider(
                value: _sizeIndex.toDouble(),
                min: 0,
                max: (_sizes.length - 1).toDouble(),
                divisions: _sizes.length - 1,
                activeColor: colors.accent,
                inactiveColor: colors.rule,
                onChanged: (value) => _setSize(value.round()),
              ),
            ),
            AppIconButton(
              icon: AppIcons.aa,
              color: colors.ink2,
              onTap: _sizeIndex == _sizes.length - 1
                  ? null
                  : () => _setSize(_sizeIndex + 1),
              semanticsLabel: S.current.displayLargerA11y,
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        Text(
          S.current.displayFont,
          style: AppType.label.copyWith(color: colors.ink),
        ),
        const SizedBox(height: AppSpace.s2),
        Row(
          children: [
            Expanded(
              child: _FontCard(
                label: S.current.fontSerif,
                // Thẻ "Aa" vẽ bằng CHÍNH phông chữ đó: chọn bằng mắt.
                sampleStyle: AppType.readTitle,
                isSelected: _display.font == ReaderFont.serif,
                onTap: () => _update(_display.copyWith(font: ReaderFont.serif)),
              ),
            ),
            const SizedBox(width: AppSpace.s2),
            Expanded(
              child: _FontCard(
                label: S.current.fontSans,
                sampleStyle: AppType.headline,
                isSelected: _display.font == ReaderFont.sans,
                onTap: () => _update(_display.copyWith(font: ReaderFont.sans)),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        Text(
          S.current.displayBg,
          style: AppType.label.copyWith(color: colors.ink),
        ),
        const SizedBox(height: AppSpace.s2),
        Row(
          children: [
            for (final background in ReaderBackground.values) ...[
              if (background != ReaderBackground.values.first)
                const SizedBox(width: AppSpace.s3),
              _BackgroundDot(
                background: background,
                isSelected: _display.background == background,
                onTap: () => _update(_display.copyWith(background: background)),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpace.s4),
      ],
    );
  }
}

String _backgroundLabel(ReaderBackground background) {
  switch (background) {
    case ReaderBackground.system:
      return S.current.bgSystem;
    case ReaderBackground.light:
      return S.current.bgLight;
    case ReaderBackground.sepia:
      return S.current.bgSepia;
    case ReaderBackground.dark:
      return S.current.bgDark;
  }
}

/// Màu nền lấy từ chính bộ token của nền đó.
Color _backgroundSwatch(ReaderBackground background) {
  switch (background) {
    case ReaderBackground.system:
    case ReaderBackground.light:
      return AppColors.light.bg;
    case ReaderBackground.sepia:
      return AppColors.sepia.bg;
    case ReaderBackground.dark:
      return AppColors.dark.bg;
  }
}

class _FontCard extends StatelessWidget {
  const _FontCard({
    required this.label,
    required this.sampleStyle,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final TextStyle sampleStyle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppTapTarget(
      onTap: onTap,
      scaleOnPress: false,
      semanticsLabel: label,
      semanticsSelected: isSelected,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
        decoration: BoxDecoration(
          color: isSelected ? colors.accentSoft : colors.bg,
          borderRadius: BorderRadius.circular(AppRadius.control),
          border: Border.all(
            color: isSelected ? colors.accent : colors.rule,
            width: AppBorder.control,
          ),
        ),
        child: Column(
          // Thẻ co theo nội dung: nằm trong Row nên Column mặc định `max` sẽ
          // nở ra hết chiều cao còn lại.
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Aa',
              style: sampleStyle.copyWith(color: colors.ink),
            ),
            const SizedBox(height: AppSpace.s1),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppType.caption.copyWith(color: colors.ink2),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackgroundDot extends StatelessWidget {
  const _BackgroundDot({
    required this.background,
    required this.isSelected,
    required this.onTap,
  });

  final ReaderBackground background;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppTapTarget(
      onTap: onTap,
      semanticsLabel: _backgroundLabel(background),
      semanticsSelected: isSelected,
      child: Container(
        width: AppSize.buttonSm,
        height: AppSize.buttonSm,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _backgroundSwatch(background),
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? colors.accent : colors.rule,
            width: isSelected ? AppBorder.mark : AppBorder.hairline,
          ),
        ),
        child: isSelected
            ? Icon(AppIcons.check, size: AppSize.iconXs, color: colors.accent)
            : null,
      ),
    );
  }
}
