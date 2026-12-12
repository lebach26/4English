import 'dart:async';

import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _Bridge implements MlKitBridge {
  final Set<String> downloaded = {};
  final List<String> calls = [];
  Completer<void>? downloadGate;
  bool failDownload = false;
  bool failTranslate = false;

  @override
  Future<bool> isModelDownloaded(String bcpCode) async {
    calls.add('check:$bcpCode');

    return downloaded.contains(bcpCode);
  }

  @override
  Future<bool> downloadModel(String bcpCode, {required bool wifiOnly}) async {
    calls.add('download:$bcpCode:${wifiOnly ? 'wifi' : 'any'}');
    if (downloadGate != null) {
      await downloadGate!.future;
    }
    if (failDownload) {
      throw PlatformException(code: 'download', message: 'no space');
    }
    downloaded.add(bcpCode);

    return true;
  }

  @override
  Future<String> translate(String translatorId, String text) async {
    calls.add('translate:$translatorId');
    if (failTranslate) {
      throw PlatformException(code: 'error translating');
    }

    return 'VI: $text';
  }

  @override
  Future<void> close(String translatorId) async =>
      calls.add('close:$translatorId');
}

class _Net implements ConnectivityRepository {
  bool online = true;
  bool unmetered = true;

  @override
  Future<bool> isOnline() async => online;

  @override
  Future<bool> isOnUnmeteredNetwork() async => unmetered;

  @override
  Stream<bool> watchOnline() => Stream.value(online);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Bridge bridge;
  late _Net net;
  late MlKitTranslationService service;

  setUp(() {
    bridge = _Bridge();
    net = _Net();
    service = MlKitTranslationService(bridge, net);
  });

  group('MlKitTranslationService', () {
    test(
        'chưa có mô hình: KHÔNG gọi dịch (tránh plugin tự tải bằng dữ liệu di '
        'động); còn mạng → modelMissing, mất mạng → offlineNoModel', () async {
      final online = await service.translate('Hello.');
      net.online = false;
      final offline = await service.translate('Hello.');

      expect(online.failure, TranslationFailure.modelMissing);
      expect(offline.failure, TranslationFailure.offlineNoModel);
      expect(bridge.calls.where((c) => c.startsWith('translate')), isEmpty);
      expect(service.state, TranslationModelState.notDownloaded);
    });

    test('tải cả en và vi; nhiều lời gọi tải cùng lúc dùng chung một lần',
        () async {
      bridge.downloadGate = Completer();
      final states = <TranslationModelState>[];
      final sub = service.watch().listen(states.add);

      final a = service.download(unmeteredOnly: true);
      final b = service.download(unmeteredOnly: true);
      expect(service.state, TranslationModelState.downloading);
      bridge.downloadGate!.complete();

      expect(await a, TranslationModelState.ready);
      expect(await b, TranslationModelState.ready);
      expect(
        bridge.calls.where((c) => c.startsWith('download')).toList(),
        ['download:en:wifi', 'download:vi:wifi'],
      );
      await Future<void>.delayed(Duration.zero);
      expect(states, contains(TranslationModelState.downloading));
      expect(states.last, TranslationModelState.ready);
      await sub.cancel();
    });

    test('tải lỗi → failed, tải lại được', () async {
      bridge.failDownload = true;
      expect(
        await service.download(unmeteredOnly: false),
        TranslationModelState.failed,
      );

      bridge.failDownload = false;
      expect(
        await service.download(unmeteredOnly: false),
        TranslationModelState.ready,
      );
      expect(bridge.calls, contains('download:vi:any'));
    });

    test('đã có mô hình: dịch; một bộ dịch dùng lại cho mọi câu', () async {
      bridge.downloaded.addAll({'en', 'vi'});

      final a = await service.translate('One.');
      final b = await service.translate('Two.');

      expect(a.text, 'VI: One.');
      expect(b.text, 'VI: Two.');
      final ids = bridge.calls.where((c) => c.startsWith('translate')).toSet();
      expect(ids, hasLength(1));
      // Kiểm tra mô hình chỉ một lần, không mỗi câu.
      expect(bridge.calls.where((c) => c == 'check:vi'), hasLength(1));
    });

    test('release đóng bộ dịch; câu sau tạo bộ dịch mới (YC-3.8)', () async {
      bridge.downloaded.addAll({'en', 'vi'});
      await service.translate('One.');

      await service.release();
      await service.translate('Two.');

      final translateIds =
          bridge.calls.where((c) => c.startsWith('translate')).toList();
      expect(bridge.calls.where((c) => c.startsWith('close')), hasLength(1));
      expect(translateIds.toSet(), hasLength(2));
    });

    test(
        'lỗi khi dịch → failed, không báo thành công; lần sau kiểm lại mô hình',
        () async {
      bridge.downloaded.addAll({'en', 'vi'});
      bridge.failTranslate = true;

      final r = await service.translate('One.');

      expect(r.failure, TranslationFailure.failed);
      expect(service.state, TranslationModelState.unknown);
    });
  });

  group('PluginMlKitBridge — đúng kênh và tham số của plugin 0.11.1', () {
    const channel = MethodChannel('google_mlkit_on_device_translator');
    final calls = <MethodCall>[];

    setUp(() {
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        switch (call.method) {
          // Đúng giao thức native: "check" trả bool, "download" trả chuỗi
          // "success".
          case 'nlp#manageLanguageModelModels':
            return (call.arguments as Map)['task'] == 'check'
                ? true
                : 'success';
          case 'nlp#startLanguageTranslator':
            return 'Xin chào.';
          default:
            return null;
        }
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('kiểm tra, tải, dịch, đóng', () async {
      final bridge = PluginMlKitBridge();

      expect(await bridge.isModelDownloaded('vi'), isTrue);
      expect(await bridge.downloadModel('vi', wifiOnly: true), isTrue);
      expect(await bridge.translate('t1', 'Hello.'), 'Xin chào.');
      await bridge.translate('t1', 'Again.');
      await bridge.close('t1');

      expect(calls[0].arguments, {'task': 'check', 'model': 'vi'});
      expect(calls[1].arguments, {
        'task': 'download',
        'model': 'vi',
        'wifi': true,
      });
      final translateArgs = calls[2].arguments as Map;
      expect(translateArgs['source'], 'en');
      expect(translateArgs['target'], 'vi');
      expect(translateArgs['text'], 'Hello.');
      // Cùng một bộ dịch native cho hai câu.
      expect((calls[3].arguments as Map)['id'], translateArgs['id']);
      expect(calls[4].method, 'nlp#closeLanguageTranslator');
    });
  });
}
