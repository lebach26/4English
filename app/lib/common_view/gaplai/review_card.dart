import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — thẻ Gặp lại
///
/// Hệ thống thiết kế 0.3.1, thành phần gốc `ReviewCard`:
///
/// > Nền `surface`, bo `large` 24, đệm 20; nội dung dài thì cuộn trong thẻ,
/// > thanh chấm luôn ở đáy.
///
/// Mặt trước theo câu: ô chữ cái nguồn 20, tên bài và lúc lưu (`caption`); câu
/// gốc `readCard` với từ được tô; dòng nhắc `callout`; nút đầy ngang Lật thẻ.
/// Mặt trước theo từ: từ `wordL` 28/700 và nút phát âm, căn giữa.
///
/// High-fidelity 0.8 thêm "hai lớp thẻ mờ phía sau" để cho biết còn thẻ —
/// [ReviewCardStack] lo phần đó.
class ReviewCard extends StatelessWidget {
  const ReviewCard({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.s5),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.large),
      ),
      child: child,
    );
  }
}

/// Hai lớp thẻ mờ phía sau: "Cảm giác 'chồng thẻ' quen thuộc của ứng dụng ôn
/// hiện đại; cho biết còn thẻ."
class ReviewCardStack extends StatelessWidget {
  const ReviewCardStack({
    required this.child,
    this.remaining = 0,
    super.key,
  });

  final Widget child;

  /// Số thẻ còn lại; từ 1 thì vẽ một lớp, từ 2 thì vẽ hai lớp.
  final int remaining;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Stack(
      children: [
        if (remaining >= 2)
          Positioned(
            left: AppSpace.s3,
            right: AppSpace.s3,
            top: 0,
            child: _GhostCard(color: colors.surface, opacity: 0.4),
          ),
        if (remaining >= 1)
          Positioned(
            left: AppSpace.s2 - 2,
            right: AppSpace.s2 - 2,
            top: AppSpace.s2,
            child: _GhostCard(color: colors.surface, opacity: 0.7),
          ),
        Padding(
          padding: EdgeInsets.only(
            top: remaining >= 1 ? AppSpace.s4 : 0,
          ),
          child: child,
        ),
      ],
    );
  }
}

class _GhostCard extends StatelessWidget {
  const _GhostCard({required this.color, required this.opacity});

  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: Container(
        height: AppSpace.s9,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadius.large),
        ),
      ),
    );
  }
}

/// Gaplai Design System — thanh chấm
///
/// Hệ thống thiết kế 0.3.1, thành phần `GradeBar`:
///
/// > Chỉ hiện sau khi lật. Hai nút cùng cỡ 50, cùng độ nặng: Chưa nhớ (nền
/// > `surface`, biểu tượng lặp) và Nhớ (nền `okSoft`, dấu tích `ok`) (#80);
/// > dòng nhỏ dưới mỗi nút. Cỡ chữ lớn: xếp dọc, Nhớ ở TRÊN.
///
/// Hai nút cùng độ nặng thị giác là yêu cầu YC-5.7: không nghiêng người dùng
/// về phía bấm "Nhớ", nếu không lịch ôn sẽ kém chính xác.
class GradeBar extends StatelessWidget {
  const GradeBar({
    required this.forgotLabel,
    required this.forgotHint,
    required this.rememberedLabel,
    required this.rememberedHint,
    required this.onForgot,
    required this.onRemembered,
    super.key,
  });

  /// `rvForgot` = "Chưa nhớ".
  final String forgotLabel;

  /// `rvForgotHint` = "Quay lại cuối lượt".
  final String forgotHint;

  /// `rvRemembered` = "Nhớ".
  final String rememberedLabel;

  /// `rvRememberedHint(days)` = "Gặp lại sau N ngày".
  final String rememberedHint;

  final VoidCallback onForgot;
  final VoidCallback onRemembered;

  @override
  Widget build(BuildContext context) {
    final forgot = _GradeOption(
      hint: forgotHint,
      button: AppButton(
        label: forgotLabel,
        variant: AppButtonVariant.neutral,
        icon: AppIcons.refresh,
        isExpanded: true,
        onPressed: onForgot,
      ),
    );

    final remembered = _GradeOption(
      hint: rememberedHint,
      button: AppButton(
        label: rememberedLabel,
        variant: AppButtonVariant.ok,
        icon: AppIcons.check,
        isExpanded: true,
        onPressed: onRemembered,
      ),
    );

    if (context.isLargeText) {
      // Nhớ ở trên khi xếp dọc.
      return Column(
        children: [
          remembered,
          const SizedBox(height: AppSpace.s2),
          forgot,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: forgot),
        const SizedBox(width: AppSpace.s2),
        Expanded(child: remembered),
      ],
    );
  }
}

/// Nút chấm kèm dòng hệ quả ngay dưới: "để chấm thật".
class _GradeOption extends StatelessWidget {
  const _GradeOption({required this.button, required this.hint});

  final Widget button;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        button,
        const SizedBox(height: AppSpace.s1),
        Text(
          hint,
          textAlign: TextAlign.center,
          style: AppType.caption.copyWith(color: context.colors.ink2),
        ),
      ],
    );
  }
}

/// Gaplai Design System — hiệu ứng lật thẻ
///
/// Hệ thống thiết kế 0.3.1, bảng Chuyển động — "Lật thẻ":
///
/// > Hai nửa 120 ms: xoay quanh trục dọc accelerate, đổi mặt, decelerate.
/// > 0° → 90° → mặt sau −90° → 0°. Chạm thêm khi đang lật bị bỏ qua.
/// > Giảm chuyển động: mờ 120 ms.
///
/// Hai nửa chạy NỐI TIẾP — tại 90° thẻ đứng nghiêng nên không bao giờ thấy
/// hai mặt cùng lúc.
class FlipCard extends StatefulWidget {
  const FlipCard({
    required this.showBack,
    required this.front,
    required this.back,
    super.key,
  });

  final bool showBack;
  final Widget front;
  final Widget back;

  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.flipHalf * 2,
    value: 1,
  );

  /// Mặt đang hiện ở nửa đầu (trước khi đổi mặt).
  late bool _fromBack = widget.showBack;

  @override
  void didUpdateWidget(FlipCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showBack != widget.showBack) {
      _fromBack = oldWidget.showBack;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final face = widget.showBack ? widget.back : widget.front;

    if (context.reduceMotion) {
      return AnimatedSwitcher(
        duration: AppMotion.reduced,
        child: KeyedSubtree(key: ValueKey<bool>(widget.showBack), child: face),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final firstHalf = t < 0.5;
        // Nửa đầu accelerate 0 → 90°, nửa sau decelerate −90° → 0°.
        final angle = firstHalf
            ? AppMotion.accelerate.transform(t * 2) * (math.pi / 2)
            : -(1 - AppMotion.decelerate.transform((t - 0.5) * 2)) *
                (math.pi / 2);
        final shown = firstHalf && _controller.isAnimating
            ? (_fromBack ? widget.back : widget.front)
            : face;

        return IgnorePointer(
          // Chạm thêm trong lúc lật bị bỏ qua.
          ignoring: _controller.isAnimating,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            child: shown,
          ),
        );
      },
    );
  }
}
