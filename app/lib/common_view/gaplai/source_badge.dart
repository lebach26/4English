import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — ô chữ cái của nguồn bài
///
/// Hệ thống thiết kế 0.3.1, mục "Ô chữ cái của nguồn bài":
///
/// > Chữ cái đầu của tên miền gốc, viết hoa, chữ trắng. Màu là
/// > `kFaviconPalette[hash(tên miền) % 8]`, nên cùng một nguồn luôn cùng màu.
/// > Cả 8 màu cho chữ trắng từ 4,95:1. Bo khoảng 28% cạnh; cỡ 34 ở thẻ, 22 ở
/// > dòng nguồn, 20 ở thẻ Gặp lại.
///
/// Bản 0 cố ý KHÔNG dùng favicon thật: "Cần tải mạng và lưu trữ; ô chữ cái đủ
/// nhận ra bài" (High-fidelity 0.8, mục "Đã cân nhắc nhưng không làm").
class SourceBadge extends StatelessWidget {
  const SourceBadge({
    required this.domain,
    this.size = card,
    super.key,
  });

  /// Cỡ ở thẻ Đọc tiếp và hàng Lịch sử.
  static const double card = 34;

  /// Cỡ ở dòng nguồn (khối Gặp lại, Chi tiết bài).
  static const double row = 22;

  /// Cỡ ở thẻ Gặp lại.
  static const double reviewCard = 20;

  /// Tên miền gốc, ví dụ `worknotes.example`.
  final String domain;

  final double size;

  /// Màu ổn định theo tên miền: cùng nguồn luôn cùng màu.
  static Color colorOf(String domain) {
    final key = domain.trim().toLowerCase();
    var hash = 0;
    for (final unit in key.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }

    return kFaviconPalette[hash % kFaviconPalette.length];
  }

  /// Chữ cái đầu của tên miền, viết hoa. Bài không có tiêu đề cũng dùng hàm
  /// này nên không bao giờ rỗng.
  static String letterOf(String domain) {
    final trimmed = domain.trim();

    return trimmed.isEmpty ? '?' : trimmed.substring(0, 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colorOf(domain),
          // "Bo khoảng 28% cạnh".
          borderRadius: BorderRadius.circular(size * 0.28),
        ),
        child: Text(
          letterOf(domain),
          style: AppType.caption.copyWith(
            color: const Color(0xFFFFFFFF),
            fontWeight: FontWeight.w700,
            fontSize: size * 0.38,
            height: 1,
          ),
        ),
      ),
    );
  }
}
