import 'package:app/common_view/smooth_border/component/smooth_border_radius.dart';
import 'package:app/common_view/smooth_border/component/smooth_radius.dart';
import 'package:app/common_view/smooth_border/component/smooth_rectangle_border.dart';
import 'package:flutter/material.dart';

class DecorationStyle {
  DecorationStyle._();

  static Color get devideColor => const Color.fromRGBO(0, 0, 0, 0.06);

  static Widget get devider => Container(
        color: devideColor,
        height: 0.5,
      );

  static Border get border =>
      Border.all(color: const Color.fromRGBO(0, 0, 0, 0.06), width: 0.5);

  static BorderSide get borderSide =>
      const BorderSide(color: Color.fromRGBO(0, 0, 0, 0.06), width: 0.5);

  static BorderRadius smoothBorderRadio({required double radius}) {
    return SmoothBorderRadius(cornerRadius: radius, cornerSmoothing: 0.6);
  }

  static Decoration circle({required Color color, Border? border}) =>
      BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: border,
      );
  static ShapeDecoration round(
      {required double radius,
      bool topLeft = true,
      bool topRight = true,
      bool bottomLeft = true,
      bool bottomRight = true,
      BorderSide? borderSide,
      Gradient? gradient,
      List<BoxShadow>? shadows,
      required Color color}) {
    return ShapeDecoration(
      color: gradient != null ? null : color,
      gradient: gradient,
      shape: SmoothRectangleBorder(
        side: borderSide ?? BorderSide.none,
        borderRadius: SmoothBorderRadius.only(
          topLeft: SmoothRadius(
            cornerRadius: topLeft ? radius : 0,
            cornerSmoothing: 0.6,
          ),
          topRight: SmoothRadius(
            cornerRadius: topRight ? radius : 0,
            cornerSmoothing: 0.6,
          ),
          bottomLeft: SmoothRadius(
            cornerRadius: bottomLeft ? radius : 0,
            cornerSmoothing: 0.6,
          ),
          bottomRight: SmoothRadius(
            cornerRadius: bottomRight ? radius : 0,
            cornerSmoothing: 0.6,
          ),
        ),
      ),
      shadows: shadows,
    );
  }
}
