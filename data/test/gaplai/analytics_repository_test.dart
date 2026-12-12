import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeTransport implements AnalyticsTransport {
  bool online = true;
  final List<QueuedEvent> sent = [];
  Map<String, Object> lastCommon = const {};

  @override
  bool get isConfigured => true;

  @override
  Future<bool> send(
    List<QueuedEvent> events, {
    required Map<String, Object> common,
  }) async {
    if (!online) {
      return false;
    }
    sent.addAll(events);
    lastCommon = common;

    return true;
  }
}

void main() {
  late SharedPreferences prefs;
  late SettingsRepositoryImpl settings;
  late _FakeTransport transport;
  late AnalyticsRepositoryImpl analytics;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    settings = SettingsRepositoryImpl(prefs);
    transport = _FakeTransport();
    analytics = AnalyticsRepositoryImpl(prefs, settings, transport, AppInfo());
  });

  Future<void> grant() => settings.update((s) => s.copyWith(
        consent: ConsentRecord(
          granted: true,
          at: DateTime.now(),
          policyVersion: '1.1',
        ),
      ));

  test('chưa đồng ý thì không ghi, không gửi (YC-9.1, YC-6.2)', () async {
    await analytics.track(AnalyticsEvent.vocabExported);

    expect(analytics.pendingCount, 0);
    expect(transport.sent, isEmpty);
  });

  test('đồng ý ở OB-01: consent_changed rồi first_open với thời điểm gốc',
      () async {
    final firstOpen = DateTime.utc(2026, 10, 1, 8);
    await analytics.recordFirstOpen(firstOpen);
    await grant();
    await analytics.consentGranted(atOnboarding: true);
    await analytics.flush();

    expect(transport.sent.map((e) => e.name), ['consent_changed', 'first_open']);
    expect(transport.sent.last.at, firstOpen);
    expect(transport.sent.first.properties, {'state': 'granted'});
    expect(transport.sent.first.installId, settings.current.installId);
    expect(transport.lastCommon.keys, containsAll(['platform', 'app_version']));
  });

  test('không đồng ý ở OB-01 rồi bật ở ST-02: không gửi first_open', () async {
    await analytics.recordFirstOpen(DateTime.utc(2026, 10, 1));
    await analytics.consentDeclinedAtOnboarding();
    await grant();
    await analytics.consentGranted(atOnboarding: false);
    await analytics.flush();

    expect(transport.sent.map((e) => e.name), ['consent_changed']);
  });

  test('mất mạng: giữ trong hàng đợi trên máy, gửi khi có mạng (YC-9.3)',
      () async {
    await grant();
    transport.online = false;
    await analytics.track(AnalyticsEvent.cardAnswered(
      cardType: CardType.bySentence,
      remembered: true,
    ));
    await analytics.flush();
    expect(analytics.pendingCount, 1);

    // Hàng đợi còn sau khi mở lại ứng dụng.
    final reopened =
        AnalyticsRepositoryImpl(prefs, settings, transport, AppInfo());
    expect(reopened.pendingCount, 1);

    transport.online = true;
    await reopened.flush();
    expect(reopened.pendingCount, 0);
    expect(transport.sent.single.properties, {
      'card_type': 'sentence',
      'result': 'remembered',
    });
  });

  test('rút đồng ý: xóa hàng đợi, không gửi gì (YC-6.4, #85)', () async {
    await grant();
    transport.online = false;
    await analytics.track(AnalyticsEvent.vocabExported);
    await settings.update((s) => s.copyWith(
          consent: ConsentRecord(
            granted: false,
            at: DateTime.now(),
            policyVersion: '1.1',
          ),
        ));
    await analytics.consentWithdrawn();
    transport.online = true;
    await analytics.flush();

    expect(analytics.pendingCount, 0);
    expect(transport.sent, isEmpty);
  });

  test('mã cài đặt và định danh bản ghi là UUID v4 (events.json)', () {
    final id = GaplaiLocalStore.newId();

    expect(
      RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')
          .hasMatch(id),
      isTrue,
    );
  });

  group('AnalyticsEvent — chỉ giá trị trong đặc tả (YC-9.2)', () {
    test('article_opened: open_index 1, 2, 3+', () {
      AnalyticsEvent opened(int i) => AnalyticsEvent.articleOpened(
            method: OpenMethod.pasteLink,
            display: ArticleDisplay.original,
            openIndex: i,
          );

      expect(opened(1).properties, {
        'method': 'paste_link',
        'display': 'original',
        'open_index': '1',
      });
      expect(opened(2).properties['open_index'], '2');
      expect(opened(7).properties['open_index'], '3+');
    });

    test('continue_dismissed làm tròn xuống theo nấc 10%', () {
      expect(
        AnalyticsEvent.continueDismissed(progress: 0.47).properties,
        {'progress_bucket': '40'},
      );
      expect(
        AnalyticsEvent.continueDismissed(progress: 1).properties,
        {'progress_bucket': '90'},
      );
    });

    test('word_looked_up: highlighted luôn false ở menu chọn chữ', () {
      final event = AnalyticsEvent.wordLookedUp(
        inDictionary: true,
        fromProcessText: true,
        highlighted: true,
        isPhrase: false,
      );

      expect(event.properties['highlighted'], isFalse);
      expect(event.properties['source'], 'process_text');
    });

    test('sentence_translated lỗi có error_type, thành công thì không', () {
      expect(AnalyticsEvent.sentenceTranslated().properties, {
        'result': 'success',
      });
      expect(
        AnalyticsEvent.sentenceTranslated(
          failure: TranslationFailure.offlineNoModel,
        ).properties,
        {'result': 'error', 'error_type': 'offline_no_model'},
      );
    });
  });
}
