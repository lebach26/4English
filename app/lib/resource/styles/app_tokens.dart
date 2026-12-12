// SINH TỰ ĐỘNG từ tokens/build_tokens.py (bản 0.2). Không sửa tay.
import 'package:flutter/material.dart';

@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({required this.bg, required this.surface, required this.raised, required this.code, required this.ink, required this.ink2, required this.inkFaint, required this.rule, required this.accent, required this.onAccent, required this.accentSoft, required this.hl, required this.hlPressed, required this.hlLine, required this.ok, required this.onOk, required this.okSoft, required this.danger, required this.onDanger, required this.snack, required this.onSnack, required this.infoHl, required this.infoLine, required this.scrim, required this.scrimStrong});
  final Color bg;
  final Color surface;
  final Color raised;
  final Color code;
  final Color ink;
  final Color ink2;
  final Color inkFaint;
  final Color rule;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color hl;
  final Color hlPressed;
  final Color hlLine;
  final Color ok;
  final Color onOk;
  final Color okSoft;
  final Color danger;
  final Color onDanger;
  final Color snack;
  final Color onSnack;
  final Color infoHl;
  final Color infoLine;
  final Color scrim, scrimStrong;

  static const light = AppColors(bg: Color(0xFFFFFFFF), surface: Color(0xFFF7F6F3), raised: Color(0xFFFFFFFF), code: Color(0xFFF1EFEA), ink: Color(0xFF222222), ink2: Color(0xFF6B6B6B), inkFaint: Color(0xFF9A9893), rule: Color(0xFFECE9E3), accent: Color(0xFFBD4235), onAccent: Color(0xFFFFFFFF), accentSoft: Color(0xFFFCECE9), hl: Color(0xFFFFF1C2), hlPressed: Color(0xFFFFE08A), hlLine: Color(0xFFB7791F), ok: Color(0xFF2E7D4F), onOk: Color(0xFFFFFFFF), okSoft: Color(0xFFE6F2EA), danger: Color(0xFF8E2A1F), onDanger: Color(0xFFFFFFFF), snack: Color(0xFF2B2B2D), onSnack: Color(0xFFF2F1EE), infoHl: Color(0xFFE3EEFF), infoLine: Color(0xFF2F6BD9), scrim: Color.fromRGBO(20, 15, 10, 0.1), scrimStrong: Color.fromRGBO(20, 15, 10, 0.32));
  static const dark = AppColors(bg: Color(0xFF1C1C1E), surface: Color(0xFF2A2A2C), raised: Color(0xFF343436), code: Color(0xFF242426), ink: Color(0xFFE8E6E3), ink2: Color(0xFFA3A19D), inkFaint: Color(0xFF7C7A76), rule: Color(0xFF38383B), accent: Color(0xFFF08A7E), onAccent: Color(0xFF1C1C1E), accentSoft: Color(0xFF3D2522), hl: Color(0xFF4A3A12), hlPressed: Color(0xFF6B5419), hlLine: Color(0xFFE0A93B), ok: Color(0xFF5DBB7E), onOk: Color(0xFF1C1C1E), okSoft: Color(0xFF1E3326), danger: Color(0xFFFFB4AB), onDanger: Color(0xFF1C1C1E), snack: Color(0xFFE8E6E3), onSnack: Color(0xFF1C1C1E), infoHl: Color(0xFF1E3357), infoLine: Color(0xFF6EA8FF), scrim: Color.fromRGBO(0, 0, 0, 0.3), scrimStrong: Color.fromRGBO(0, 0, 0, 0.55));
  static const sepia = AppColors(bg: Color(0xFFF6EEDC), surface: Color(0xFFEDE2C9), raised: Color(0xFFF6EEDC), code: Color(0xFFEDE2C9), ink: Color(0xFF3B2F25), ink2: Color(0xFF6E5D4B), inkFaint: Color(0xFF8C7B66), rule: Color(0xFFDCCFB2), accent: Color(0xFFAD3B2F), onAccent: Color(0xFFFFFFFF), accentSoft: Color(0xFFF5DCD2), hl: Color(0xFFF7D98C), hlPressed: Color(0xFFF0C65A), hlLine: Color(0xFF9A6414), ok: Color(0xFF2E7D4F), onOk: Color(0xFFFFFFFF), okSoft: Color(0xFFE3EAD6), danger: Color(0xFF8E2A1F), onDanger: Color(0xFFFFFFFF), snack: Color(0xFF3B2F25), onSnack: Color(0xFFF6EEDC), infoHl: Color(0xFFE3EEFF), infoLine: Color(0xFF2F6BD9), scrim: Color.fromRGBO(40, 25, 10, 0.1), scrimStrong: Color.fromRGBO(40, 25, 10, 0.32));

  @override
  AppColors copyWith() => this;
  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) => t < 0.5 ? this : (other as AppColors);
}

const List<Color> kFaviconPalette = [Color(0xFF3D6B8F), Color(0xFF5B6B3D), Color(0xFF7A4E8C), Color(0xFF8C6A3D), Color(0xFF2F7A69), Color(0xFF5A5A8C), Color(0xFF8C4A5E), Color(0xFF7A5A2E)];
/// Ô chữ cái của nguồn bài: màu = kFaviconPalette[hash(tên miền gốc) % 8]; chữ trắng, chữ cái đầu tên miền, viết hoa.

class AppType {
  AppType._();
  static const display = TextStyle(fontFamily: 'BeVietnamPro', fontSize: 30, height: 1.2, fontWeight: FontWeight.w700, letterSpacing: -0.6);
  static const wordL = TextStyle(fontFamily: 'BeVietnamPro', fontSize: 28, height: 1.2143, fontWeight: FontWeight.w700, letterSpacing: -0.42);
  static const headline = TextStyle(fontFamily: 'BeVietnamPro', fontSize: 24, height: 1.25, fontWeight: FontWeight.w700, letterSpacing: -0.24);
  static const word = TextStyle(fontFamily: 'BeVietnamPro', fontSize: 24, height: 1.25, fontWeight: FontWeight.w600, letterSpacing: -0.24);
  static const title = TextStyle(fontFamily: 'BeVietnamPro', fontSize: 20, height: 1.3, fontWeight: FontWeight.w600, letterSpacing: 0);
  static const titleS = TextStyle(fontFamily: 'BeVietnamPro', fontSize: 17, height: 1.4118, fontWeight: FontWeight.w600, letterSpacing: 0);
  static const body = TextStyle(fontFamily: 'BeVietnamPro', fontSize: 16, height: 1.5, fontWeight: FontWeight.w400, letterSpacing: 0);
  static const bodyStrong = TextStyle(fontFamily: 'BeVietnamPro', fontSize: 16, height: 1.375, fontWeight: FontWeight.w600, letterSpacing: 0);
  static const bodyS = TextStyle(fontFamily: 'BeVietnamPro', fontSize: 15, height: 1.4667, fontWeight: FontWeight.w400, letterSpacing: 0);
  static const label = TextStyle(fontFamily: 'BeVietnamPro', fontSize: 15, height: 1.3333, fontWeight: FontWeight.w600, letterSpacing: 0);
  static const callout = TextStyle(fontFamily: 'BeVietnamPro', fontSize: 14, height: 1.4286, fontWeight: FontWeight.w400, letterSpacing: 0);
  static const caption = TextStyle(fontFamily: 'BeVietnamPro', fontSize: 13, height: 1.3846, fontWeight: FontWeight.w400, letterSpacing: 0);
  static const overline = TextStyle(fontFamily: 'BeVietnamPro', fontSize: 12, height: 1.3333, fontWeight: FontWeight.w600, letterSpacing: 0.72);
  static const tab = TextStyle(fontFamily: 'BeVietnamPro', fontSize: 12, height: 1.3333, fontWeight: FontWeight.w500, letterSpacing: 0);
  static const readTitle = TextStyle(fontFamily: 'Literata', fontSize: 26, height: 1.3077, fontWeight: FontWeight.w600, letterSpacing: -0.13);
  static const readBody = TextStyle(fontFamily: 'Literata', fontSize: 18, height: 1.6111, fontWeight: FontWeight.w400, letterSpacing: 0);
  static const readCard = TextStyle(fontFamily: 'Literata', fontSize: 22, height: 1.5, fontWeight: FontWeight.w400, letterSpacing: 0);
  static const readQuote = TextStyle(fontFamily: 'Literata', fontSize: 17, height: 1.5294, fontWeight: FontWeight.w400, letterSpacing: 0);
  static const readSmall = TextStyle(fontFamily: 'Literata', fontSize: 16, height: 1.5625, fontWeight: FontWeight.w400, letterSpacing: 0);
  static const readExample = TextStyle(fontFamily: 'Literata', fontSize: 14, height: 1.4286, fontWeight: FontWeight.w400, letterSpacing: 0, fontStyle: FontStyle.italic);
  static const ipa = TextStyle(fontFamily: 'NotoSans', fontSize: 14, height: 1.4286, fontWeight: FontWeight.w400, letterSpacing: 0);
  static const code = TextStyle(fontFamily: 'JetBrainsMono', fontSize: 13, height: 1.5385, fontWeight: FontWeight.w400, letterSpacing: 0);
}

class AppSpace {
  AppSpace._();
  static const double s0 = 2;
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s7 = 32;
  static const double s8 = 40;
  static const double s9 = 48;
  static const double s10 = 56;
}

class AppRadius {
  AppRadius._();
  static const double mark = 3;
  static const double sm = 10;
  static const double control = 12;
  static const double inner = 16;
  static const double card = 20;
  static const double large = 24;
  static const double pill = 999;
}

class AppSize {
  AppSize._();
  static const double touchMin = 48;
  static const double button = 50;
  static const double buttonSm = 40;
  static const double field = 52;
  static const double topbar = 48;
  static const double nav = 58;
  static const double fab = 58;
  static const double icon = 24;
  static const double iconS = 18;
  static const double iconXs = 15;
  static const double play = 40;
  static const double gutter = 20;
  static const double readerMax = 680;
}

class AppMotion {
  AppMotion._();
  static const Curve standard = Cubic(0.2, 0, 0, 1);
  static const Curve decelerate = Cubic(0.05, 0.7, 0.1, 1);
  static const Curve accelerate = Cubic(0.3, 0, 0.8, 0.15);
  static const Curve linear = Cubic(0, 0, 1, 1);
  static const Duration press = Duration(milliseconds: 100); // standard
  static const Duration fast = Duration(milliseconds: 150); // standard
  static const Duration base = Duration(milliseconds: 200); // standard
  static const Duration sheetIn = Duration(milliseconds: 260); // decelerate
  static const Duration sheetOut = Duration(milliseconds: 200); // accelerate
  static const Duration pushIn = Duration(milliseconds: 280); // decelerate
  static const Duration pushOut = Duration(milliseconds: 220); // accelerate
  static const Duration tab = Duration(milliseconds: 150); // standard
  static const Duration flipHalf = Duration(milliseconds: 120); // standard
  static const Duration cardAdvance = Duration(milliseconds: 200); // decelerate
  static const Duration snackIn = Duration(milliseconds: 180); // decelerate
  static const Duration snackOut = Duration(milliseconds: 120); // accelerate
  static const Duration saveMark = Duration(milliseconds: 220); // decelerate
  static const Duration progress = Duration(milliseconds: 120); // linear
  static const Duration reduced = Duration(milliseconds: 120); // linear
  static const Duration holdSnack = Duration(milliseconds: 5000);
  static const Duration holdSnackScreenReader = Duration(milliseconds: 8000);
  static const Duration holdToast = Duration(milliseconds: 2400);
  static const Duration holdEnterSlowNotice = Duration(milliseconds: 8000);
  static const Duration holdSkeletonLoop = Duration(milliseconds: 1600);
  /// Khi MediaQuery.disableAnimations: mọi chuyển động dùng reduced (120 ms, chỉ đổi độ mờ).
}

class AppElevation {
  AppElevation._();
  static const e1Light = [BoxShadow(color: Color.fromRGBO(20, 15, 10, .06), offset: Offset(0, -8), blurRadius: 24)];
  static const e2Light = [BoxShadow(color: Color.fromRGBO(20, 15, 10, .14), offset: Offset(0, 6), blurRadius: 20), BoxShadow(color: Color.fromRGBO(20, 15, 10, .08), offset: Offset(0, 1), blurRadius: 3)];
  static const e2Dark = [BoxShadow(color: Color.fromRGBO(0, 0, 0, .45), offset: Offset(0, 6), blurRadius: 20)];
}
