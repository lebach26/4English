import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:domain/domain.dart';
import 'package:injectable/injectable.dart';
import 'package:shared/shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Một sự kiện trong hàng đợi trên máy, giữ thời điểm gốc (YC-9.3) và mã cài
/// đặt tại lúc xảy ra — sau khi xóa toàn bộ dữ liệu, sự kiện mới mang mã mới
/// và không nối với sự kiện cũ (YC-6.5, #88).
class QueuedEvent {
  const QueuedEvent({
    required this.name,
    required this.properties,
    required this.at,
    required this.installId,
  });

  factory QueuedEvent.fromJson(Map<String, Object?> j) => QueuedEvent(
        name: j['name'] as String? ?? '',
        properties: (j['properties'] as Map?)?.cast<String, Object>() ?? const {},
        at: DateTime.tryParse(j['at'] as String? ?? '')?.toUtc() ??
            DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        installId: j['installId'] as String? ?? '',
      );

  final String name;
  final Map<String, Object> properties;
  final DateTime at;
  final String installId;

  Map<String, Object?> toJson() => {
        'name': name,
        'properties': properties,
        'at': at.toUtc().toIso8601String(),
        'installId': installId,
      };
}

/// Nơi gửi sự kiện đi. Trả về `true` khi đã gửi xong (xóa khỏi hàng đợi).
abstract class AnalyticsTransport {
  bool get isConfigured;

  Future<bool> send(List<QueuedEvent> events, {required Map<String, Object> common});
}

/// Gửi lô sự kiện tới PostHog (Q7, YC-9.5).
///
/// Khóa dự án và máy chủ lấy từ `--dart-define=POSTHOG_API_KEY=…` và
/// `--dart-define=POSTHOG_HOST=…`; không có khóa thì không gửi gì, sự kiện nằm
/// trong hàng đợi. Chỉ gửi tên sự kiện, thời điểm, `distinct_id` = mã cài đặt
/// và các thuộc tính trong đặc tả — không bật tự thu thập, không thông tin
/// thiết bị ngoài nền tảng và phiên bản (YC-9.2, YC-9.5). Việc bỏ IP và tắt
/// GeoIP là cấu hình của dự án PostHog.
@LazySingleton(as: AnalyticsTransport)
class PostHogTransport implements AnalyticsTransport {
  PostHogTransport() : _dio = Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ));

  static const String _apiKey = String.fromEnvironment('POSTHOG_API_KEY');
  static const String _host = String.fromEnvironment(
    'POSTHOG_HOST',
    defaultValue: 'https://eu.i.posthog.com',
  );

  final Dio _dio;

  @override
  bool get isConfigured => _apiKey.isNotEmpty;

  @override
  Future<bool> send(
    List<QueuedEvent> events, {
    required Map<String, Object> common,
  }) async {
    if (!isConfigured || events.isEmpty) {
      return false;
    }
    try {
      final response = await _dio.post<Object?>(
        '$_host/batch/',
        data: {
          'api_key': _apiKey,
          'batch': [
            for (final e in events)
              {
                'event': e.name,
                'distinct_id': e.installId,
                'timestamp': e.at.toUtc().toIso8601String(),
                'properties': {
                  ...common,
                  ...e.properties,
                  // Không tạo hồ sơ người dùng; sự kiện chỉ gắn mã cài đặt.
                  r'$process_person_profile': false,
                },
              },
          ],
        },
      );

      return (response.statusCode ?? 0) ~/ 100 == 2;
    } on DioException {
      // Mất mạng hoặc máy chủ lỗi: giữ hàng đợi, gửi lần sau (YC-9.3).
      return false;
    }
  }
}

/// Hàng đợi sự kiện có cổng đồng ý — requirements YC-9, YC-6.1–6.4.
@LazySingleton(as: AnalyticsRepository)
class AnalyticsRepositoryImpl implements AnalyticsRepository {
  AnalyticsRepositoryImpl(
    this._prefs,
    this._settings,
    this._transport,
    this._appInfo,
  ) {
    _queue.addAll(_readQueue());
  }

  static const String queueKey = 'gaplai_event_queue_v1';
  static const String firstOpenKey = 'gaplai_first_open_at';

  /// Giữ tối đa từng này sự kiện chờ; quá thì bỏ cái cũ nhất.
  static const int maxQueue = 1000;

  /// Gửi theo lô để không giữ kết nối quá lâu.
  static const int batchSize = 50;

  final SharedPreferences _prefs;
  final SettingsRepository _settings;
  final AnalyticsTransport _transport;
  final AppInfo _appInfo;
  final List<QueuedEvent> _queue = [];
  Future<void>? _flushing;

  List<QueuedEvent> _readQueue() {
    final raw = _prefs.getString(queueKey);
    if (raw == null) {
      return const [];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((m) => QueuedEvent.fromJson(m.cast<String, Object?>()))
            .toList();
      }
    } on FormatException {
      // Hàng đợi hỏng: bỏ, không làm sập ứng dụng.
    }

    return const [];
  }

  Future<void> _saveQueue() => _prefs.setString(
        queueKey,
        jsonEncode(_queue.map((e) => e.toJson()).toList()),
      );

  bool get _hasConsent => _settings.current.hasConsent;

  @override
  int get pendingCount => _queue.length;

  Future<void> _enqueue(AnalyticsEvent event, DateTime at) async {
    _queue.add(QueuedEvent(
      name: event.name,
      properties: event.properties,
      at: at.toUtc(),
      installId: _settings.current.installId,
    ));
    if (_queue.length > maxQueue) {
      _queue.removeRange(0, _queue.length - maxQueue);
    }
    await _saveQueue();
  }

  @override
  Future<void> track(AnalyticsEvent event) async {
    // Chưa đồng ý hoặc đã rút: không ghi, không gửi (YC-6.2, YC-9.1).
    if (!_hasConsent) {
      return;
    }
    await _enqueue(event, DateTime.now());
    unawaited(flush());
  }

  @override
  Future<void> recordFirstOpen(DateTime at) async {
    if (_prefs.getString(firstOpenKey) == null) {
      await _prefs.setString(firstOpenKey, at.toUtc().toIso8601String());
    }
  }

  @override
  Future<void> consentGranted({required bool atOnboarding}) async {
    final now = DateTime.now();
    await _enqueue(AnalyticsEvent.consentGranted, now);
    // first_open chỉ gửi khi đồng ý ở OB-01, ngay sau consent_changed, với
    // thời điểm gốc (YC-9.1).
    final firstOpen = DateTime.tryParse(_prefs.getString(firstOpenKey) ?? '');
    if (atOnboarding && firstOpen != null) {
      await _enqueue(AnalyticsEvent.firstOpen, firstOpen);
    }
    await _prefs.remove(firstOpenKey);
    unawaited(flush());
  }

  @override
  Future<void> consentDeclinedAtOnboarding() => _prefs.remove(firstOpenKey);

  @override
  Future<void> consentWithdrawn() async {
    // Dừng gửi ngay và xóa sự kiện chưa gửi (YC-6.4). Không gửi gì (#85).
    _queue.clear();
    await _saveQueue();
  }

  @override
  Future<void> flush() {
    return _flushing ??= _doFlush().whenComplete(() => _flushing = null);
  }

  Future<void> _doFlush() async {
    if (!_hasConsent || !_transport.isConfigured) {
      return;
    }
    final common = <String, Object>{
      'platform': Platform.isIOS ? 'ios' : 'android',
      'app_version': _appInfo.versionName,
    };
    while (_queue.isNotEmpty && _hasConsent) {
      final batch = _queue.take(batchSize).toList();
      final sent = await _transport.send(batch, common: common);
      if (!sent) {
        return;
      }
      // Hàng đợi có thể bị xóa trong lúc gửi (rút đồng ý): chỉ bỏ đúng lô đã gửi.
      _queue.removeWhere(batch.contains);
      await _saveQueue();
    }
  }
}
