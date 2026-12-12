import 'dart:convert';

import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeTransport implements ErrorTransport {
  bool configured = true;
  final List<Map<String, Object?>> sent = [];

  @override
  bool get isConfigured => configured;

  @override
  Future<void> send(Map<String, Object?> event) async => sent.add(event);
}

/// Lỗi có thông điệp chứa nội dung người dùng — không được rời khỏi máy.
class _ReaderCrash implements Exception {
  @override
  String toString() =>
      'Failed on https://news.example/secret-story while reading '
      '"Employees now negotiate their working hours"';
}

final StackTrace _trace = StackTrace.fromString('''
#0      ReaderBloc._onProgress (package:app/ui/reader/bloc/reader_bloc.dart:88:7)
#1      Bloc.on.<anonymous closure> (package:bloc/src/bloc.dart:229:26)
#2      _rootRunUnary (dart:async/zone.dart:1407:47)
#3      main (file:///C:/Users/someone/project/app/lib/main.dart:20:3)
''');

void main() {
  late SettingsRepositoryImpl settings;
  late _FakeTransport transport;
  late ErrorReporterImpl reporter;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    settings = SettingsRepositoryImpl(await SharedPreferences.getInstance());
    transport = _FakeTransport();
    reporter = ErrorReporterImpl(settings, transport, AppInfo());
  });

  Future<void> consent({required bool granted}) =>
      settings.update((s) => s.copyWith(
            consent: ConsentRecord(
              granted: granted,
              at: DateTime.now(),
              policyVersion: '1.1',
            ),
          ));

  test('chưa đồng ý hoặc từ chối: không gửi báo cáo lỗi (#87)', () async {
    await reporter.report(_ReaderCrash(), _trace);
    await consent(granted: false);
    await reporter.report(StateError('x'), _trace);

    expect(transport.sent, isEmpty);
  });

  test('đã đồng ý: gửi loại lỗi và vị trí, KHÔNG gửi thông điệp (YC-6.7)',
      () async {
    await consent(granted: true);

    await reporter.report(_ReaderCrash(), _trace);

    final event = transport.sent.single;
    final encoded = jsonEncode(event);
    expect(encoded, isNot(contains('news.example')));
    expect(encoded, isNot(contains('negotiate')));
    // Đường dẫn tệp trên máy (có thể chứa tên người dùng) bị bỏ.
    expect(encoded, isNot(contains('someone')));

    final exception = ((event['exception']! as Map)['values']! as List).single
        as Map<String, Object?>;
    expect(exception['type'], '_ReaderCrash');
    expect(exception.containsKey('value'), isFalse);
    final frames = ((exception['stacktrace']! as Map)['frames']! as List)
        .cast<Map<String, Object?>>();
    // Cũ nhất trước; khung cuối là chỗ lỗi xảy ra.
    expect(
        frames.last['module'], 'package:app/ui/reader/bloc/reader_bloc.dart');
    expect(frames.last['lineno'], 88);
    expect(frames.last['in_app'], isTrue);
    expect(frames.first['module'], 'dart:async/zone.dart');
    expect(frames.first['in_app'], isFalse);
    expect(event['event_id'], matches(RegExp(r'^[0-9a-f]{32}$')));
  });

  test('rút đồng ý: dừng gửi ngay (YC-6.4)', () async {
    await consent(granted: true);
    await reporter.report(StateError('a'), _trace);
    await consent(granted: false);
    await reporter.report(ArgumentError('b'), _trace);

    expect(transport.sent, hasLength(1));
  });

  test('lỗi lặp cùng chỗ chỉ gửi một lần; mỗi phiên có giới hạn', () async {
    await consent(granted: true);
    for (var i = 0; i < 5; i++) {
      await reporter.report(StateError('loop $i'), _trace);
    }
    expect(transport.sent, hasLength(1));

    for (var i = 0; i < ErrorReporterImpl.maxPerSession + 5; i++) {
      await reporter.report(
        StateError('x'),
        StackTrace.fromString(
          '#0      f (package:app/a.dart:$i:1)',
        ),
      );
    }
    expect(transport.sent, hasLength(ErrorReporterImpl.maxPerSession));
  });

  test('chưa cấu hình DSN: không gửi gì', () async {
    await consent(granted: true);
    transport.configured = false;

    await reporter.report(StateError('x'), _trace);

    expect(transport.sent, isEmpty);
  });

  test('đọc DSN Sentry thành nơi gửi envelope và khóa công khai', () {
    final parsed = SentryEnvelopeTransport.parseDsn(
      'https://abc123@o42.ingest.sentry.io/7',
    )!;
    expect(
      parsed.endpoint.toString(),
      'https://o42.ingest.sentry.io/api/7/envelope/',
    );
    expect(parsed.key, 'abc123');
    expect(SentryEnvelopeTransport.parseDsn(''), isNull);
    expect(SentryEnvelopeTransport.parseDsn('not a dsn'), isNull);
  });
}
