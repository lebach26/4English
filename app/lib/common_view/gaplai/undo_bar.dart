import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — thanh Hoàn tác
///
/// Hệ thống thiết kế 0.3.1:
///
/// > Nền `snack`, bo 12, cao từ 48, chữ 14, nút chữ gạch chân 48 × 48, e2.
/// > 5 giây, 8 giây với trình đọc màn hình. Không che nút.
///
/// Và mục Bố cục chung:
///
/// > Cách 8 phía trên thanh dưới, hoặc phía trên thanh nút ở đáy; không bao
/// > giờ che nút. Nút nổi dịch lên cùng lúc.
///
/// Thay cho hộp thoại xác nhận: mọi thao tác xóa đều xóa ngay rồi cho hoàn tác
/// (YC-8.5, YC-10.8).
class UndoBar extends StatelessWidget {
  const UndoBar({
    required this.message,
    required this.undoLabel,
    required this.onUndo,
    super.key,
  });

  /// `continueDismissedSnack`, `entryDeletedSnack`, `rvSnackRemembered`…
  final String message;

  /// `commonUndo` = "Hoàn tác".
  final String undoLabel;

  final VoidCallback onUndo;

  /// Thời gian giữ thanh: 5 giây, 8 giây khi bật trình đọc màn hình.
  static Duration holdDuration(BuildContext context) => context.screenReaderOn
      ? AppMotion.holdSnackScreenReader
      : AppMotion.holdSnack;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSize.touchMin),
        padding: const EdgeInsets.only(left: AppSpace.s4, right: AppSpace.s1),
        decoration: BoxDecoration(
          color: colors.snack,
          borderRadius: BorderRadius.circular(AppRadius.control),
          boxShadow: context.elevation2,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                message,
                style: AppType.callout.copyWith(color: colors.onSnack),
              ),
            ),
            AppTapTarget(
              onTap: onUndo,
              child: Text(
                undoLabel,
                style: AppType.callout.copyWith(
                  color: colors.onSnack,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.underline,
                  decorationColor: colors.onSnack,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gaplai Design System — thông báo nhanh
///
/// Hệ thống thiết kế 0.3.1, bảng Chuyển động, dòng "Thông báo nhanh": mờ
/// 150 ms, giữ 2,4 giây ([AppMotion.holdToast]), "nói kết quả mà không chặn".
///
/// Dùng cho: `audioNoVoice`, `privacyOnToast`, `rvExitToast`,
/// `settingsExportEmpty`, `wipeDoneToast`.
class AppToast extends StatelessWidget {
  const AppToast({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s4,
          vertical: AppSpace.s3,
        ),
        decoration: BoxDecoration(
          color: colors.snack,
          borderRadius: BorderRadius.circular(AppRadius.control),
          boxShadow: context.elevation2,
        ),
        child: Text(
          message,
          style: AppType.callout.copyWith(color: colors.onSnack),
        ),
      ),
    );
  }
}
