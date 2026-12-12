import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:location/location.dart';

@LazySingleton()
class LocationDataSource {
  late final Location _location = Location();

  Future<LocationData?> getGpsLocation() async {
    bool serviceEnabled;
    PermissionStatus permissionGranted;
    serviceEnabled = await _location.serviceEnabled();
    if (!serviceEnabled) {
      serviceEnabled = await _location.requestService();
      if (!serviceEnabled) {
        return null;
      }
    }

    permissionGranted = await _location.hasPermission();
    if (permissionGranted == PermissionStatus.denied) {
      permissionGranted = await _location.requestPermission();
      if (permissionGranted != PermissionStatus.granted) {
        return null;
      }
    }

    return _location.getLocation();
  }
}
