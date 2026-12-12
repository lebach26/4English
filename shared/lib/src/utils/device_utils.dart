import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';

import '../../../shared.dart';

class DeviceUtils {
  const DeviceUtils._();
  static DeviceType deviceType = _getDeviceType();

  static Future<String> getDeviceId() async {
    final deviceInfo = DeviceInfoPlugin();
    if (Platform.isIOS) {
      final iosDeviceInfo = await deviceInfo.iosInfo;

      return iosDeviceInfo.identifierForVendor ?? '';
    } else {
      final androidDeviceInfo = await deviceInfo.androidInfo;

      return androidDeviceInfo.id;
    }
  }

  static Future<String> getDeviceModelName() async {
    final DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
    if (Platform.isIOS) {
      final IosDeviceInfo iosInfo = await deviceInfo.iosInfo;

      // device_info_plus 9.x: `name` là non-nullable nên bỏ `?? ''`.
      return iosInfo.name;
    } else {
      final AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;

      return '${androidInfo.brand} ${androidInfo.device}';
    }
  }

  static DeviceType _getDeviceType() {
    // `MediaQueryData.fromWindow` và `WidgetsBinding.instance.window` đã bị
    // deprecated từ v3.7 (chuẩn bị cho multi-window) và sẽ bị xoá.
    // Hàm này là static initializer nên không có BuildContext -> dùng
    // implicitView của PlatformDispatcher thay cho View.of(context).
    final view = WidgetsBinding.instance.platformDispatcher.implicitView;

    // implicitView có thể null (multi-window hoặc chưa có view nào).
    // Mặc định về mobile để không ném lỗi lúc khởi tạo.
    if (view == null) {
      return DeviceType.mobile;
    }

    final data = MediaQueryData.fromView(view);

    return data.size.shortestSide < DeviceConstants.maxMobileWidthForDeviceType
        ? DeviceType.mobile
        : DeviceType.tablet;
  }
}
