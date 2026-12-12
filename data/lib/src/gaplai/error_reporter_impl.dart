import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:domain/domain.dart';
import 'package:injectable/injectable.dart';
import 'package:shared/shared.dart';

/// Một khung trong vết ngăn xếp, đã bỏ mọi thứ ngoài vị trí trong mã.
class ErrorFrame {
  const ErrorFrame({
    required this.function,
    required this.module,
    this.line,
    this.column,
    this.inApp = false,
  });

  final String function;

  /// `package:app/ui/reader/reader_page.dart`, `dart:async`…
  final String module;
  final int? line;
  final int? column;
  final bool inApp;
}

/// Biến lỗi thành sự kiện Sentry KHÔNG chứa nội dung người dùng (YC-6.7).
class ErrorEventBuilder {
  const ErrorEventBuilder();

  static const Set<String> _ownPackages = {'app', 'data', 'domain', 'shared'};

  static final RegExp _frame = RegExp(
    r'^#\d+\s+(.+?)\s+\((.+?)(?::(\d+))?(?::(\d+))?\)$',
  );

  /// Vết ngăn xếp Dart → các khung, thứ tự cũ nhất trước (như Sentry cần).
  List<ErrorFrame> frames(StackTrace? stackTrace) {
    if (stackTrace == null) {
      return const [];
    }
    final result = <ErrorFrame>[];
    for (final raw in stackTrace.toString().split('\n')) {
      final match = _frame.firstMatch(raw.trim());
      if (match == null) {
        continue;
      }
      final location = match.group(2)!;
      // Chỉ giữ thư viện Dart và gói; bỏ đường dẫn tệp trên máy.
      if (!location.startsWith('package:') && !location.startsWith('dart:')) {
        continue;
      }
      final package = location.startsWith('package:')
          ? location.substring(8).split('/').first
          : '';
      result.add(ErrorFrame(
        function: match.group(1)!,
        module: location,
        line: int.tryParse(match.group(3) ?? ''),
        column: int.tryParse(match.group(4) ?? ''),
        inApp: _ownPackages.contains(package),
      ));
    }

    return result.reversed.toList();
  }

  /// Tên loại lỗi, không kèm thông điệp. Lỗi khung giao diện bọc ngoài
  /// (`FlutterErrorDetails`) đã được tháo ở chỗ gọi.
  String type(Object error) => error.runtimeType.toString();

  Map<String, Object?> event({
    required Object error,
    required StackTrace? stackTrace,
    required bool fatal,
    required String eventId,
    required DateTime at,
    required String release,
    required String environment,
  }) =>
      {
        'event_id': eventId,
        'timestamp': at.toUtc().toIso8601String(),
        'platform': 'dart',
        'level': fatal ? 'fatal' : 'error',
        'release': release,
        'environment': environment,
        'contexts': {
          'os': {'name': Platform.operatingSystem},
        },
        'exception': {
          'values': [
            {
              'type': type(error),
              // Chỉ lỗi không được xử lý (bắt ở gốc ứng dụng) mới tới đây.
              'mechanism': {'type': 'generic', 'handled': false},
              'stacktrace': {
                'frames': [
                  for (final f in frames(stackTrace))
                    {
                      'function': f.function,
                      'module': f.module,
                      if (f.line != null) 'lineno': f.line,
                      if (f.column != null) 'colno': f.column,
                      'in_app': f.inApp,
                    },
                ],
              },
            },
          ],
        },
      };
}

/// Gửi sự kiện lỗi tới Sentry.
abstract class ErrorTransport {
  bool get isConfigured;

  Future<void> send(Map<String, Object?> event);
}

/// Gửi qua giao thức envelope HTTP của Sentry, bằng Dart thuần (không cần
/// SDK native). DSN đưa vào lúc build: `--dart-define=SENTRY_DSN=…`; không có
/// DSN thì không gửi gì.
@LazySingleton(as: ErrorTransport)
class SentryEnvelopeTransport implements ErrorTransport {
  SentryEnvelopeTransport()
      : _dio = Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ));

  static const String _dsn = String.fromEnvironment('SENTRY_DSN');

  final Dio _dio;

  /// `https://<khóa>@<máy chủ>/<project>` → nơi gửi và khóa công khai.
  static ({Uri endpoint, String key})? parseDsn(String dsn) {
    final uri = Uri.tryParse(dsn);
    if (uri == null ||
        uri.userInfo.isEmpty ||
        uri.pathSegments.isEmpty ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      return null;
    }
    final project = uri.pathSegments.last;
    final prefix = uri.pathSegments.take(uri.pathSegments.length - 1).join('/');

    return (
      endpoint: uri.replace(
        userInfo: '',
        path: '${prefix.isEmpty ? '' : '/$prefix'}/api/$project/envelope/',
      ),
      key: uri.userInfo.split(':').first,
    );
  }

  @override
  bool get isConfigured => parseDsn(_dsn) != null;

  @override
  Future<void> send(Map<String, Object?> event) async {
    final target = parseDsn(_dsn);
    if (target == null) {
      return;
    }
    final envelope = [
      jsonEncode({
        'event_id': event['event_id'],
        'sent_at': DateTime.now().toUtc().toIso8601String(),
      }),
      jsonEncode({'type': 'event', 'content_type': 'application/json'}),
      jsonEncode(event),
    ].join('\n');
    try {
      await _dio.postUri<Object?>(
        target.endpoint,
        data: envelope,
        options: Options(headers: {
          'Content-Type': 'application/x-sentry-envelope',
          'X-Sentry-Auth': 'Sentry sentry_version=7, '
              'sentry_key=${target.key}, sentry_client=gaplai-dart/1.0',
        }),
      );
    } on DioException {
      // Mất mạng hoặc máy chủ lỗi: bỏ qua; báo lỗi không được gây lỗi mới.
    }
  }
}

/// Báo cáo lỗi có cổng đồng ý — requirements YC-6.1 (1.0), YC-6.7, #87.
@LazySingleton(as: ErrorReporter)
class ErrorReporterImpl implements ErrorReporter {
  ErrorReporterImpl(this._settings, this._transport, this._appInfo);

  final SettingsRepository _settings;
  final ErrorTransport _transport;
  final AppInfo _appInfo;
  final ErrorEventBuilder _builder = const ErrorEventBuilder();

  /// Một lỗi lặp trong vòng dựng giao diện có thể bắn hàng trăm lần mỗi giây:
  /// mỗi phiên gửi tối đa chừng này, và không gửi trùng một loại ở một chỗ.
  static const int maxPerSession = 20;

  int _sent = 0;
  final Set<String> _seen = {};
  static final Random _random = Random.secure();

  @override
  Future<void> report(
    Object error,
    StackTrace? stackTrace, {
    bool fatal = false,
  }) async {
    try {
      if (!(_settings.current.consent?.granted ?? false) ||
          !_transport.isConfigured ||
          _sent >= maxPerSession) {
        return;
      }
      final frames = _builder.frames(stackTrace);
      final top = frames.isEmpty ? '' : frames.last.module;
      final signature =
          '${_builder.type(error)}@$top:${frames.lastOrNull?.line}';
      if (!_seen.add(signature)) {
        return;
      }
      _sent++;
      await _transport.send(_builder.event(
        error: error,
        stackTrace: stackTrace,
        fatal: fatal,
        eventId: List.generate(
          16,
          (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
        ).join(),
        at: DateTime.now(),
        release: 'gaplai@${_appInfo.versionName}+${_appInfo.versionCode}',
        environment: const bool.fromEnvironment('dart.vm.product')
            ? 'production'
            : 'debug',
      ));
    } catch (_) {
      // Báo lỗi không bao giờ ném lỗi ra ngoài.
    }
  }
}
