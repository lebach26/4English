import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — ba bộ nền (sáng, tối, kem)
///
/// Token màu nằm trong [AppColors] (`app_tokens.dart`, sinh tự động) và được
/// gắn vào [ThemeData] dưới dạng `ThemeExtension`, đúng như mục "Bàn giao cho
/// Flutter" của Hệ thống thiết kế 0.3.1:
///
/// > `AppColors` là ThemeExtension với ba bộ `light`, `dark`, `sepia`.
///
/// Nền kem KHÔNG phải một `themeMode` của ứng dụng: nó chỉ bọc màn đọc và tấm
/// trượt mở trên màn đọc. Dùng [AppThemes.readerTheme] cho việc đó.
///
/// Đọc màu trong widget: `context.colors.accent` (xem `app_theme_x.dart`).
class AppThemes {
  const AppThemes._();

  static ThemeData light = _build(Brightness.light, AppColors.light);

  static ThemeData dark = _build(Brightness.dark, AppColors.dark);

  static ThemeData sepia = _build(Brightness.light, AppColors.sepia);

  /// Bọc riêng cây widget của màn đọc để đổi nền mà không đổi theme cả app.
  ///
  /// `Theme(data: AppThemes.readerTheme(context, ReaderBackground.sepia), …)`
  static ThemeData readerTheme(BuildContext context, AppColors colors) {
    return _build(
      colors == AppColors.dark ? Brightness.dark : Brightness.light,
      colors,
    );
  }

  static ThemeData _build(Brightness brightness, AppColors colors) {
    final base = ThemeData(brightness: brightness, useMaterial3: true);

    return base.copyWith(
      extensions: <ThemeExtension<dynamic>>[colors],
      scaffoldBackgroundColor: colors.bg,
      canvasColor: colors.bg,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      splashFactory: NoSplash.splashFactory,
      dividerColor: colors.rule,
      // Vùng chạm tối thiểu 48 × 48 cho mọi điều khiển Material (NFR-15).
      materialTapTargetSize: MaterialTapTargetSize.padded,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: colors.accent,
        onPrimary: colors.onAccent,
        primaryContainer: colors.accentSoft,
        onPrimaryContainer: colors.ink,
        secondary: colors.ok,
        onSecondary: colors.onOk,
        secondaryContainer: colors.okSoft,
        onSecondaryContainer: colors.ink,
        surface: colors.surface,
        onSurface: colors.ink,
        surfaceContainerHighest: colors.raised,
        onSurfaceVariant: colors.ink2,
        outline: colors.rule,
        outlineVariant: colors.rule,
        error: colors.danger,
        onError: colors.onDanger,
        inverseSurface: colors.snack,
        onInverseSurface: colors.onSnack,
        shadow: colors.scrimStrong,
        scrim: colors.scrim,
      ),
      textTheme: _textTheme(colors),
      iconTheme: IconThemeData(color: colors.ink, size: AppSize.icon),
      dividerTheme: DividerThemeData(
        color: colors.rule,
        thickness: AppBorder.hairline,
        space: AppBorder.hairline,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.bg,
        foregroundColor: colors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: AppSize.topbar,
        centerTitle: true,
        titleTextStyle: AppType.titleS.copyWith(color: colors.ink),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: colors.scrim,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.large),
          ),
        ),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: colors.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.large)),
        ),
        titleTextStyle: AppType.title.copyWith(color: colors.ink),
        contentTextStyle: AppType.bodyS.copyWith(color: colors.ink2),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: colors.accent,
        selectionColor: colors.accentSoft,
        selectionHandleColor: colors.accent,
      ),
    );
  }

  /// Ánh xạ thang chữ của Gaplai sang `TextTheme` để các widget Material sẵn có
  /// (menu, hộp thoại hệ thống…) không rơi về Roboto.
  static TextTheme _textTheme(AppColors colors) {
    final ink = colors.ink;
    final ink2 = colors.ink2;

    return TextTheme(
      displayLarge: AppType.display.copyWith(color: ink),
      displayMedium: AppType.wordL.copyWith(color: ink),
      displaySmall: AppType.headline.copyWith(color: ink),
      headlineLarge: AppType.headline.copyWith(color: ink),
      headlineMedium: AppType.word.copyWith(color: ink),
      headlineSmall: AppType.title.copyWith(color: ink),
      titleLarge: AppType.title.copyWith(color: ink),
      titleMedium: AppType.titleS.copyWith(color: ink),
      titleSmall: AppType.bodyStrong.copyWith(color: ink),
      bodyLarge: AppType.body.copyWith(color: ink),
      bodyMedium: AppType.bodyS.copyWith(color: ink),
      bodySmall: AppType.callout.copyWith(color: ink2),
      labelLarge: AppType.label.copyWith(color: ink),
      labelMedium: AppType.caption.copyWith(color: ink2),
      labelSmall: AppType.overline.copyWith(color: ink2),
    );
  }
}

/// Độ dày viền — Hệ thống thiết kế 0.3.1, mục "Viền".
///
/// Không có trong `app_tokens.dart` (bản 0.2 chưa sinh nhóm này) nên khai báo
/// ở đây để widget không gõ số thô.
class AppBorder {
  const AppBorder._();

  /// Đường kẻ, viền khối.
  static const double hairline = 1;

  /// Viền của điều khiển (nút viền, ô nhập, viên chữ).
  static const double control = 1.5;

  /// Gạch chân dấu tô và vòng tập trung.
  static const double mark = 2;

  /// Vạch tiến độ đọc.
  static const double progress = 3;
}

// ---------------------------------------------------------------------------
// Tương thích ngược: `AppBloc` vẫn ghi lại lựa chọn sáng/tối qua enum này.
// ---------------------------------------------------------------------------

enum AppThemeType { light, dark }

class AppThemeSetting {
  const AppThemeSetting._();

  static AppThemeType currentAppThemeType = AppThemeType.light;
}
