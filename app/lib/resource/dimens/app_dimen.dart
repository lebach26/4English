import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared/shared.dart';

class AppDimen {
  AppDimen._({
    required this.screenWidth,
    required this.screenHeight,
    required this.devicePixelRatio,
    required this.screenType,
  });

  /// Giá trị hiện hành, được cập nhật mỗi lần [AppDimen.of] được gọi.
  ///
  /// KHÔNG dùng `late` ở đây: trước đây field này là `static late` và gây
  /// `LateInitializationError`, vì các extension `.responsive()` /
  /// `.toResponsive` đọc `AppDimen.current` TRỰC TIẾP — bất kỳ widget nào
  /// build trước khi [of] được gọi lần đầu sẽ crash.
  /// Gán sẵn theo kích thước thiết kế để việc đọc luôn an toàn.
  static AppDimen current = _designDefault;

  static final _designDefault = AppDimen._(
    screenWidth: DeviceConstants.designDeviceWidth,
    screenHeight: DeviceConstants.designDeviceHeight,
    devicePixelRatio: 1,
    screenType: _getScreenType(DeviceConstants.designDeviceWidth),
  );

  final double screenWidth;
  final double screenHeight;
  final double devicePixelRatio;
  final ScreenType screenType;

  static AppDimen of(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final devicePixelRatio = MediaQuery.of(context).devicePixelRatio;

    final screen = AppDimen._(
      screenWidth: screenWidth,
      screenHeight: screenHeight,
      devicePixelRatio: devicePixelRatio,
      screenType: _getScreenType(screenWidth),
    );

    current = screen;

    return current;
  }

  double responsiveDimens({
    required double mobile,
    double? tablet,
    double? ultraTablet,
  }) {
    switch (screenType) {
      case ScreenType.mobile:
        return mobile.w;
      case ScreenType.tablet:
        return tablet?.w ??
            ((mobile * DeviceConstants.maxMobileWidth) /
                DeviceConstants.designDeviceWidth);
      case ScreenType.ultraTablet:
        return ultraTablet?.w ??
            ((mobile * DeviceConstants.maxMobileWidth) /
                DeviceConstants.designDeviceWidth);
    }
  }

  int responsiveIntValue({
    required int mobile,
    int? tablet,
    int? ultraTablet,
  }) {
    switch (screenType) {
      case ScreenType.mobile:
        return mobile;
      case ScreenType.tablet:
        return tablet ?? mobile;
      case ScreenType.ultraTablet:
        return ultraTablet ?? mobile;
    }
  }

  static ScreenType _getScreenType(double screenWidth) {
    if (screenWidth <= DeviceConstants.maxMobileWidth) {
      return ScreenType.mobile;
    } else if (screenWidth <= DeviceConstants.maxTabletWidth) {
      return ScreenType.tablet;
    } else {
      return ScreenType.ultraTablet;
    }
  }
}

extension ResponsiveDoubleExtension on double {
  double responsive({
    double? tablet,
    double? ultraTablet,
  }) {
    return AppDimen.current.responsiveDimens(
      mobile: this,
      tablet: tablet,
      ultraTablet: ultraTablet,
    );
  }
}

extension SizeUtils on num {
  double get toResponsive => AppDimen.current.responsiveDimens(
        mobile: toDouble(),
      );
  Widget get height => SizedBox(height: toDouble().toResponsive);
  Widget get width => SizedBox(width: toDouble().toResponsive);
}

enum ScreenType {
  mobile,
  tablet,
  ultraTablet,
}
