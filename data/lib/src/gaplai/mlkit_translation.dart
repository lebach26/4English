import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:injectable/injectable.dart';

/// Lời gọi xuống plugin ML Kit — tách ra để kiểm thử không cần thiết bị.
abstract class MlKitBridge {
  Future<bool> isModelDownloaded(String bcpCode);

  /// Tải mô hình; `true` khi xong hoặc đã có. [wifiOnly] = true: ML Kit chỉ
  /// tải qua Wi-Fi (chờ tới khi có Wi-Fi).
  Future<bool> downloadModel(String bcpCode, {required bool wifiOnly});

  /// Dịch bằng bộ dịch [translatorId] (tạo ở lần gọi đầu, dùng lại sau đó).
  Future<String> translate(String translatorId, String text);

  Future<void> close(String translatorId);
}

/// Cầu thật tới `google_mlkit_translation` 0.11.1.
@LazySingleton(as: MlKitBridge)
class PluginMlKitBridge implements MlKitBridge {
  final _models = OnDeviceTranslatorModelManager();
  final _translators = <String, OnDeviceTranslator>{};

  @override
  Future<bool> isModelDownloaded(String bcpCode) =>
      _models.isModelDownloaded(bcpCode);

  @override
  Future<bool> downloadModel(String bcpCode, {required bool wifiOnly}) =>
      _models.downloadModel(bcpCode, isWifiRequired: wifiOnly);

  @override
  Future<String> translate(String translatorId, String text) {
    final translator = _translators.putIfAbsent(
      translatorId,
      () => OnDeviceTranslator(
        sourceLanguage: TranslateLanguage.english,
        targetLanguage: TranslateLanguage.vietnamese,
      ),
    );

    return translator.translateText(text);
  }

  @override
  Future<void> close(String translatorId) async {
    await _translators.remove(translatorId)?.close();
  }
}

/// Dịch câu Anh–Việt trên máy bằng ML Kit — requirements YC-3.
///
/// - Miễn phí, không khóa API; câu không rời máy (YC-3.6).
/// - Mô hình tải theo yêu cầu (~30 MB mỗi ngôn ngữ theo tài liệu ML Kit), dùng
///   được ngoại tuyến sau khi tải.
/// - KHÔNG BAO GIỜ gọi dịch khi mô hình chưa có: plugin sẽ tự gọi
///   `downloadModelIfNeeded()` không kèm điều kiện Wi-Fi, tức là lặng lẽ tải
///   bằng dữ liệu di động — trái YC-3.3. Thay vào đó trả `modelMissing` để giao
///   diện tự tải (Wi-Fi) hoặc hỏi (LK-03).
/// - Một bộ dịch dùng lại cho mọi câu; [release] khi rời màn đọc (YC-3.8).
/// - ML Kit không báo tiến độ tải: giao diện chỉ hiện "Đang tải bộ dịch câu…".
@LazySingleton()
class MlKitTranslationService
    implements SentenceTranslationEngine, TranslationModelRepository {
  MlKitTranslationService(this._bridge, this._connectivity);

  final MlKitBridge _bridge;
  final ConnectivityRepository _connectivity;

  static const String source = 'en';
  static const String target = 'vi';

  TranslationModelState _state = TranslationModelState.unknown;
  final _states = StreamController<TranslationModelState>.broadcast();
  Future<TranslationModelState>? _downloading;
  int _translatorGeneration = 0;
  String? _translatorId;

  @override
  TranslationModelState get state => _state;

  @override
  Stream<TranslationModelState> watch() async* {
    yield _state;
    yield* _states.stream;
  }

  void _set(TranslationModelState state) {
    if (_state != state) {
      _state = state;
      _states.add(state);
    }
  }

  @override
  Future<TranslationModelState> refresh() async {
    if (_downloading != null) {
      return _state;
    }
    try {
      final ready = await _bridge.isModelDownloaded(source) &&
          await _bridge.isModelDownloaded(target);
      _set(ready
          ? TranslationModelState.ready
          : TranslationModelState.notDownloaded);
    } on PlatformException {
      _set(TranslationModelState.failed);
    } on MissingPluginException {
      // Nền tảng không có ML Kit (desktop, kiểm thử).
      _set(TranslationModelState.failed);
    }

    return _state;
  }

  @override
  Future<TranslationModelState> download({required bool unmeteredOnly}) =>
      _downloading ??= _download(unmeteredOnly).whenComplete(() {
        _downloading = null;
      });

  Future<TranslationModelState> _download(bool unmeteredOnly) async {
    _set(TranslationModelState.downloading);
    try {
      final ok = await _bridge.downloadModel(source, wifiOnly: unmeteredOnly) &&
          await _bridge.downloadModel(target, wifiOnly: unmeteredOnly);
      _set(ok ? TranslationModelState.ready : TranslationModelState.failed);
    } on PlatformException {
      _set(TranslationModelState.failed);
    } on MissingPluginException {
      _set(TranslationModelState.failed);
    }

    return _state;
  }

  @override
  Future<TranslationResult> translate(String text) async {
    if (_state != TranslationModelState.ready) {
      await refresh();
    }
    if (_state != TranslationModelState.ready) {
      final online = await _isOnline();

      return TranslationResult.failure(
        online
            ? TranslationFailure.modelMissing
            : TranslationFailure.offlineNoModel,
      );
    }
    final id = _translatorId ??= 'gaplai-${++_translatorGeneration}';
    try {
      final out = (await _bridge.translate(id, text)).trim();

      return out.isEmpty
          ? const TranslationResult.failure(TranslationFailure.failed)
          : TranslationResult.success(out);
    } on PlatformException {
      // Mô hình bị xóa giữa chừng (người dùng xóa dữ liệu ứng dụng…): kiểm
      // tra lại ở lần sau.
      _set(TranslationModelState.unknown);

      return const TranslationResult.failure(TranslationFailure.failed);
    } on MissingPluginException {
      return const TranslationResult.failure(TranslationFailure.failed);
    }
  }

  @override
  Future<void> release() async {
    final id = _translatorId;
    _translatorId = null;
    if (id != null) {
      try {
        await _bridge.close(id);
      } on PlatformException {
        // Đã đóng.
      } on MissingPluginException {
        // Không có plugin.
      }
    }
  }

  Future<bool> _isOnline() async {
    try {
      return await _connectivity.isOnline();
    } catch (_) {
      return true;
    }
  }
}

/// Đăng ký một dịch vụ cho hai vai trò.
@module
abstract class TranslationModule {
  @lazySingleton
  SentenceTranslationEngine engine(MlKitTranslationService service) => service;

  @lazySingleton
  TranslationModelRepository models(MlKitTranslationService service) => service;
}
