import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

import '../../app.dart';

/// Gaplai Design System — lề và độ rộng nội dung
///
/// Hệ thống thiết kế 0.3.1, mục Bố cục chung:
///
/// > Lề 20 hai bên. Màn đọc và mọi nội dung chữ dài tối đa 680 rộng, căn giữa;
/// > trên máy tính bảng vẫn một cột.
class AppGutter extends StatelessWidget {
  const AppGutter({
    required this.child,
    this.vertical = 0,
    this.constrainWidth = true,
    super.key,
  });

  final Widget child;

  /// Khoảng trên dưới, nếu cần.
  final double vertical;

  /// Giới hạn [AppSize.readerMax] = 680 và căn giữa.
  final bool constrainWidth;

  @override
  Widget build(BuildContext context) {
    Widget content = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSize.gutter,
        vertical: vertical,
      ),
      child: child,
    );

    if (constrainWidth) {
      content = Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSize.readerMax),
          child: content,
        ),
      );
    }

    return content;
  }
}

/// Gaplai Design System — khuôn A: màn có thanh dưới
///
/// Hệ thống thiết kế 0.3.1:
///
/// > HM-01, VB-01, HS-01. Nút nổi 58 cách phải 16, cách thanh dưới 16.
///
/// Nền vẽ tràn mép, nội dung nằm trong vùng an toàn. Thanh Hoàn tác cách 8
/// phía trên thanh dưới và không bao giờ che nút; nút nổi dịch lên cùng lúc.
class TabScaffold extends StatelessWidget {
  const TabScaffold({
    required this.child,
    this.bottomNavigationBar,
    this.fab,
    this.undoBar,
    this.isUndoVisible = false,
    super.key,
  });

  final Widget child;

  /// Thanh Hoàn tác đang hiện — nút nổi dịch lên cùng lúc (YC-8.1).
  final bool isUndoVisible;

  /// [AppBottomNav] — do màn vỏ (MainPage) cung cấp.
  final Widget? bottomNavigationBar;

  /// [AppFab]; `null` khi người dùng chọn "Ô dán link trên Hôm nay" (YC-8.6).
  final Widget? fab;

  /// [UndoBar] đang hiện, nếu có.
  final Widget? undoBar;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Nút nổi dịch lên khi có thanh Hoàn tác.
    final fabBottom = isUndoVisible
        ? AppSpace.s4 + AppSize.touchMin + AppSpace.s2
        : AppSpace.s4;

    return Scaffold(
      backgroundColor: colors.bg,
      // Chạm ra ngoài ô nhập (ví dụ ô dán link ở Hôm nay) thì ẩn bàn phím.
      // translucent để tap vẫn tới được nội dung bên dưới (hàng, nút...).
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => ViewUtils.hideKeyboard(context),
        child: Stack(
          // Phủ kín body: nút nổi và thanh Hoàn tác neo theo mép dưới thật
          // (ngay trên thanh dưới), không theo chiều cao của nội dung.
          fit: StackFit.expand,
          children: [
            SafeArea(bottom: false, child: child),
            if (undoBar != null)
              Positioned(
                left: AppSize.gutter,
                right: AppSize.gutter,
                bottom: AppSpace.s2,
                child: undoBar!,
              ),
            if (fab != null)
              AnimatedPositioned(
                duration: context.motion(AppMotion.snackIn),
                curve: AppMotion.decelerate,
                right: AppSpace.s4,
                bottom: fabBottom,
                child: fab!,
              ),
          ],
        ),
      ),
      bottomNavigationBar: bottomNavigationBar,
    );
  }
}

/// Gaplai Design System — khuôn B: màn đẩy vào
///
/// Hệ thống thiết kế 0.3.1:
///
/// > VB-02, ST-01 đến ST-04, OB-01, OB-02. Không thanh dưới.
///
/// Thanh trên 48 với nút quay lại; nội dung cuộn, lề 20.
class PushScaffold extends StatelessWidget {
  const PushScaffold({
    required this.child,
    this.title,
    this.leading,
    this.actions = const [],
    this.bottomBar,
    this.undoBar,
    this.showTopBar = true,
    super.key,
  });

  final Widget child;
  final String? title;
  final Widget? leading;
  final List<Widget> actions;

  /// Thanh nút dính mép dưới, đã tính vùng an toàn.
  final Widget? bottomBar;

  final Widget? undoBar;

  /// OB-01, OB-02 không có thanh trên theo nghĩa thông thường.
  final bool showTopBar;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (showTopBar)
              AppTopBar(title: title, leading: leading, actions: actions),
            Expanded(child: child),
            if (undoBar != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSize.gutter,
                  0,
                  AppSize.gutter,
                  AppSpace.s2,
                ),
                child: undoBar!,
              ),
            if (bottomBar != null)
              SafeArea(top: false, child: bottomBar!)
            else
              const SafeArea(top: false, child: SizedBox.shrink()),
          ],
        ),
      ),
    );
  }
}

/// Gaplai Design System — khuôn C: chế độ đọc
///
/// Hệ thống thiết kế 0.3.1:
///
/// > RD-01, RD-02. Thanh trên ẩn khi cuộn xuống, hiện khi cuộn lên.
///
/// Thanh trên có: quay lại · tên nguồn · Aa, cùng vạch tiến độ 3 px. Bài đọc
/// rộng tối đa 680, căn giữa. Nền của màn đọc lấy từ [AppColors] đang bọc
/// (trắng, kem hoặc tối) — xem [AppThemes.readerTheme].
class ReaderScaffold extends StatelessWidget {
  const ReaderScaffold({
    required this.child,
    required this.topBar,
    required this.progress,
    this.isTopBarVisible = true,
    this.overlay,
    super.key,
  });

  final Widget child;
  final Widget topBar;

  /// [ReadingProgress] — vạch 3 px không số (YC-10.2).
  final Widget progress;

  /// Ẩn khi cuộn xuống, hiện khi cuộn lên (200 ms).
  final bool isTopBarVisible;

  /// Gợi ý tại chỗ ([CoachMark]) hoặc dải thông báo của RD-02.
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.bg,
      body: Stack(
        children: [
          Positioned.fill(child: child),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: AnimatedSlide(
              offset: isTopBarVisible ? Offset.zero : const Offset(0, -1),
              duration: context.motion(AppMotion.base),
              curve: AppMotion.standard,
              child: ColoredBox(
                color: colors.bg,
                child: SafeArea(
                  bottom: false,
                  child: Column(children: [topBar, progress]),
                ),
              ),
            ),
          ),
          if (overlay != null) Positioned.fill(child: overlay!),
        ],
      ),
    );
  }
}

/// Gaplai Design System — khuôn D: Gặp lại
///
/// Hệ thống thiết kế 0.3.1:
///
/// > RV-01, RV-02. Nút chấm ở mép dưới, trong tầm ngón cái.
///
/// Thanh trên: ✕ (thoát ngay, giữ kết quả) · "Còn N từ" · ⋯; dưới thanh là
/// vạch chia lượt. Thẻ ở giữa, nội dung cuộn trong thẻ.
class ReviewScaffold extends StatelessWidget {
  const ReviewScaffold({
    required this.child,
    required this.topBar,
    this.progress,
    this.gradeBar,
    this.undoBar,
    super.key,
  });

  final Widget child;
  final Widget topBar;

  /// Vạch chia lượt.
  final Widget? progress;

  /// [GradeBar] — chỉ hiện sau khi lật thẻ.
  final Widget? gradeBar;

  final Widget? undoBar;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            topBar,
            if (progress != null) progress!,
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: AppGutter(vertical: AppSpace.s4, child: child),
                  ),
                  // Thanh Hoàn tác NỔI trên vùng nút ở đáy, cách 8 — không
                  // đẩy thẻ lên (không xô bố cục), không che nút.
                  if (undoBar != null)
                    Positioned(
                      left: AppSize.gutter,
                      right: AppSize.gutter,
                      bottom: AppSpace.s2,
                      child: undoBar!,
                    ),
                ],
              ),
            ),
            if (gradeBar != null)
              SafeArea(
                top: false,
                child: AppGutter(
                  vertical: AppSpace.s2,
                  child: gradeBar!,
                ),
              )
            else
              const SafeArea(top: false, child: SizedBox.shrink()),
          ],
        ),
      ),
    );
  }
}
