import 'dart:async';
import 'dart:ui';

import 'package:app/config/app_initializer.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared/shared.dart';

import 'app/my_app.dart';
import 'config/app_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Dòng ngày, ngày lưu và "6 ngày trước" định dạng theo tiếng Việt.
  await initializeDateFormatting('vi');
  await AppInitializer(AppConfig.getInstance()).init();
  _hookErrorReporting();
  await runZonedGuarded(_runMyApp, _reportError);
}

/// Lỗi của khung giao diện và lỗi bất đồng bộ ngoài vùng (plugin, isolate
/// gốc) cũng đi qua báo cáo lỗi có cổng đồng ý (YC-6.1, #87).
void _hookErrorReporting() {
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    previous?.call(details);
    _send(details.exception, details.stack);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    _reportError(error, stack);

    return true;
  };
}

void _send(Object error, StackTrace? stackTrace) {
  if (GetIt.instance.isRegistered<ErrorReporter>()) {
    unawaited(GetIt.instance.get<ErrorReporter>().report(error, stackTrace));
  }
}

Future<LoadInitialResourceOutput> _loadInitialResource() async {
  final result = runCatching(
    action: () => GetIt.instance
        .get<LoadInitialResourceUseCase>()
        .execute(const LoadInitialResourceInput()),
  );

  return result.when(
    success: (output) => output,
    failure: (e) => const LoadInitialResourceOutput(),
  );
}

Future<void> _runMyApp() async {
  final initialResource = await _loadInitialResource();
  runApp(MyApp(initialResource: initialResource));
}

void _reportError(Object error, StackTrace stackTrace) {
  Log.e(error, stackTrace: stackTrace, name: 'Uncaught exception');
  _send(error, stackTrace);
}
