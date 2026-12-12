import 'dart:async';

import 'package:flutter/material.dart';
import 'package:resources/resources.dart';

import '../app.dart';

/// Một thanh Hoàn tác đang hiện.
class UndoRequest {
  UndoRequest({
    required this.message,
    required this.onUndo,
    this.onExpire,
  });

  final String message;
  final VoidCallback onUndo;

  /// Hết giờ mà không bấm Hoàn tác — thao tác được xác nhận.
  final VoidCallback? onExpire;
}

/// Phản hồi tạm thời dùng chung cả ứng dụng: thanh Hoàn tác và thông báo
/// nhanh (Hệ thống thiết kế 0.3.1, bảng Chuyển động).
///
/// - Thanh Hoàn tác giữ 5 giây, 8 giây khi bật trình đọc màn hình. Thanh mới
///   thay thanh cũ ngay; thao tác cũ được xác nhận (YC-8.5, YC-5.13).
/// - Thông báo nhanh giữ 2,4 giây; cái mới thay cái cũ.
///
/// Một đối tượng duy nhất cho cả ứng dụng, để thanh Hoàn tác của thao tác xóa
/// ở Chi tiết mục từ vẫn hiện sau khi màn đó đóng (bảng chuyển màn VB-02).
class AppFeedback {
  AppFeedback._();

  static final AppFeedback instance = AppFeedback._();

  final ValueNotifier<UndoRequest?> undo = ValueNotifier(null);
  final ValueNotifier<String?> toast = ValueNotifier(null);

  Timer? _undoTimer;
  Timer? _toastTimer;

  /// [screenReader]: giữ lâu hơn khi trình đọc màn hình bật.
  void showUndo(
    String message, {
    required VoidCallback onUndo,
    VoidCallback? onExpire,
    bool screenReader = false,
  }) {
    _confirmPending();
    final request = UndoRequest(
      message: message,
      onUndo: onUndo,
      onExpire: onExpire,
    );
    undo.value = request;
    _undoTimer = Timer(
      screenReader ? AppMotion.holdSnackScreenReader : AppMotion.holdSnack,
      () {
        if (identical(undo.value, request)) {
          undo.value = null;
          request.onExpire?.call();
        }
      },
    );
  }

  /// Người dùng bấm Hoàn tác.
  void performUndo() {
    final request = undo.value;
    _undoTimer?.cancel();
    undo.value = null;
    request?.onUndo();
  }

  /// Ẩn thanh và xác nhận thao tác đang chờ (ví dụ khi rời màn Gặp lại).
  void dismissUndo() => _confirmPending();

  void _confirmPending() {
    _undoTimer?.cancel();
    final pending = undo.value;
    undo.value = null;
    pending?.onExpire?.call();
  }

  void showToast(String message) {
    _toastTimer?.cancel();
    toast.value = message;
    _toastTimer = Timer(AppMotion.holdToast, () => toast.value = null);
  }
}

/// Vẽ thanh Hoàn tác đang hiện, có hiệu ứng vào/ra theo đặc tả: trượt lên
/// 8 px và mờ, vào 180 ms decelerate, ra 120 ms accelerate.
class UndoHost extends StatelessWidget {
  const UndoHost({super.key});

  @override
  Widget build(BuildContext context) {
    final feedback = AppFeedback.instance;

    return ValueListenableBuilder<UndoRequest?>(
      valueListenable: feedback.undo,
      builder: (context, request, _) => _SnackTransition(
        child: request == null
            ? const SizedBox.shrink(key: ValueKey('none'))
            : UndoBar(
                key: ObjectKey(request),
                message: request.message,
                undoLabel: S.current.commonUndo,
                onUndo: feedback.performUndo,
              ),
      ),
    );
  }
}

/// Thông báo nhanh nổi ở đáy màn hình, trên mọi màn (đặt một lần ở gốc).
class ToastHost extends StatelessWidget {
  const ToastHost({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: AppFeedback.instance.toast,
      builder: (context, message, _) => IgnorePointer(
        child: AnimatedSwitcher(
          duration: context.motion(AppMotion.fast),
          child: message == null
              ? const SizedBox.shrink()
              : AppToast(key: ValueKey(message), message: message),
        ),
      ),
    );
  }
}

class _SnackTransition extends StatelessWidget {
  const _SnackTransition({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduce = context.reduceMotion;

    return AnimatedSwitcher(
      duration: reduce ? Duration.zero : AppMotion.snackIn,
      reverseDuration: reduce ? Duration.zero : AppMotion.snackOut,
      switchInCurve: AppMotion.decelerate,
      switchOutCurve: AppMotion.accelerate,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, AppSpace.s2 * (1 - animation.value)),
            child: child,
          ),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
