import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Kết quả một lần bấm phát âm.
enum SpeakResult { started, stopped, noVoice }

/// Phát âm bằng giọng đọc có sẵn trên máy (YC-2.7, phần dự phòng).
///
/// Gói âm thanh sinh sẵn (requirements §5.2) chưa có (phụ thuộc D4), nên mọi
/// từ dùng giọng của máy, chạy offline.
///
/// Quy tắc của `AudioButton` (Hệ thống thiết kế 0.3.1):
/// - Cả ứng dụng một nguồn âm thanh tại một thời điểm.
/// - Chạm từ khác, đóng bảng tra, rời bài: dừng ngay (YC-2.8) — gọi [stop].
///
/// LỆCH VỚI THIẾT KẾ: Hệ thống thiết kế viết "Không bao giờ tự phát", nhưng
/// theo yêu cầu của chủ sản phẩm, bảng tra giờ tự phát âm ngay khi mở
/// (`LookupPanel.autoPlay`). Nút phát âm giữ nguyên để nghe lại hoặc dừng.
/// Cần ghi lại thành một quyết định trong `requirements.md` và sửa dòng quy
/// tắc ở `tokens/ds_template.html` để hai nguồn khỏi lệch nhau.
class PronunciationService {
  PronunciationService._();

  static final PronunciationService instance = PronunciationService._();

  final FlutterTts _tts = FlutterTts();
  bool _ready = false;
  bool? _hasVoice;

  /// Khóa của thứ đang phát (thường là từ), `null` khi im lặng. Nút phát âm
  /// lắng nghe để đổi sang trạng thái "Đang phát".
  final ValueNotifier<String?> playing = ValueNotifier(null);

  /// Gọi khi âm thanh bắt đầu phát — gửi `audio_played` (events.json). Gắn ở
  /// gốc ứng dụng để lớp này không phụ thuộc tầng dữ liệu.
  VoidCallback? onPlayed;

  Future<void> _ensureReady() async {
    if (_ready) {
      return;
    }
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.45);
    await _tts.setPitch(1.0);
    _tts
      ..setCompletionHandler(() => playing.value = null)
      ..setCancelHandler(() => playing.value = null)
      ..setErrorHandler((_) => playing.value = null);
    _ready = true;
  }

  Future<bool> _voiceAvailable() async {
    if (_hasVoice != null) {
      return _hasVoice!;
    }
    try {
      final available = await _tts.isLanguageAvailable('en-US');
      _hasVoice = available == true || available == 1;
    } catch (_) {
      // Một số máy không trả lời câu hỏi này; cứ thử phát.
      _hasVoice = true;
    }

    return _hasVoice!;
  }

  /// Bấm nút phát âm: đang phát chính [word] thì dừng, ngược lại phát [word].
  Future<SpeakResult> toggle(String word) async {
    if (playing.value == word) {
      await stop();

      return SpeakResult.stopped;
    }

    return speak(word);
  }

  /// [reportEvent] `false` khi âm thanh tự phát: `audio_played` trong
  /// events.json định nghĩa nguồn kích hoạt là NÚT phát âm, nên nếu tính cả
  /// lần tự phát thì chỉ số đo sai (mỗi lần chạm từ lại cộng một lần nghe).
  Future<SpeakResult> speak(String word, {bool reportEvent = true}) async {
    await stop();
    await _ensureReady();
    if (!await _voiceAvailable()) {
      return SpeakResult.noVoice;
    }
    playing.value = word;
    await _tts.speak(word);
    if (reportEvent) {
      onPlayed?.call();
    }

    return SpeakResult.started;
  }

  /// Dừng chỉ khi đang phát đúng [word].
  ///
  /// Dùng ở `dispose` của bảng tra: `AnimatedSwitcher` giữ bảng cũ thêm 120 ms
  /// để chạy hiệu ứng mờ, nên bảng cũ `dispose` SAU khi bảng mới đã bắt đầu
  /// phát âm. Gọi [stop] thẳng ở đó sẽ cắt tiếng của từ vừa chạm.
  Future<void> stopIf(String? word) async {
    if (word == null || playing.value != word) {
      return;
    }

    await stop();
  }

  /// Dừng ngay âm thanh đang phát hoặc đang chờ phát (YC-2.8).
  Future<void> stop() async {
    playing.value = null;
    try {
      await _tts.stop();
    } catch (_) {
      // Chưa khởi tạo xong thì không có gì để dừng.
    }
  }
}
