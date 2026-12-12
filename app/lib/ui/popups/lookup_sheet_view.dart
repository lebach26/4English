import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:resources/resources.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app.dart';
import 'download_model_dialog.dart';

/// Ngữ cảnh của một lần tra: câu chứa từ và bài nơi tra.
class LookupContext {
  const LookupContext({
    required this.sentence,
    this.articleId,
    this.articleTitle,
    this.articleUrl,
  });

  /// Câu gốc sẽ lưu cùng từ (YC-4.3: ứng dụng tự xác định).
  final String sentence;
  final String? articleId;
  final String? articleTitle;
  final String? articleUrl;
}

enum _TranslationStatus {
  hidden,
  loading,
  modelLoading,
  shown,
  failed,
  offline
}

/// LK-01 · Bảng tra (tấm trượt trên RD-01)
///
/// Hệ thống thiết kế 0.3.1, thành phần gốc `LookupSheet`. Thứ tự trong tấm:
/// đầu (từ · IPA · nút phát âm) → dòng dạng từ → nghĩa nhóm theo từ loại →
/// khung bản dịch câu → thanh nút dính đáy.
///
/// - Lưu một chạm, không mở màn khác (YC-4.1); chạm "Đã lưu" lần nữa là bỏ
///   lưu (YC-4.6). Ngay sau khi lưu: "Sẽ gặp lại từ ngày mai" (YC-4.11).
/// - Từ đã lưu từ trước: "Đã lưu 6 ngày trước · 2 câu gốc"; KHÔNG nói lịch
///   gặp lại (YC-8.7).
/// - Mỗi lần mở bảng đều được ghi vào lịch sử tra (YC-2.12).
/// - Đổi từ hoặc đóng bảng: dừng âm thanh ngay (YC-2.8).
class LookupPanel extends StatefulWidget {
  const LookupPanel({
    required this.text,
    required this.lookupContext,
    this.isTall = false,
    this.showSentence = false,
    this.onClose,
    this.onBackToWords,
    this.highlighted = false,
    this.fromProcessText = false,
    this.linkUrl,
    this.autoPlay = true,
    super.key,
  });

  /// Tự phát âm ngay khi bảng tra mở, không cần bấm nút phát âm.
  ///
  /// LỆCH VỚI THIẾT KẾ: Hệ thống thiết kế 0.3.1 ghi "Không bao giờ tự phát".
  /// Đổi theo yêu cầu của chủ sản phẩm; nút phát âm giữ nguyên để nghe lại
  /// hoặc dừng. Tắt cờ này nếu muốn quay về đúng thiết kế.
  final bool autoPlay;

  /// Từ nằm trong một liên kết của bài: hiện nút "Mở liên kết" (YC-1.5a).
  /// Chạm chữ trong liên kết luôn là tra; liên kết chỉ mở qua nút này.
  final String? linkUrl;

  /// Từ đang được tô vì đã lưu — thuộc tính `highlighted` của
  /// `word_looked_up` (đo tỷ lệ tra lại từ đã lưu, YC-9.4).
  final bool highlighted;

  /// Tra từ menu chọn chữ của ứng dụng khác (LK-02, YC-1.12).
  final bool fromProcessText;

  /// Chữ người dùng chạm hoặc kéo chọn.
  final String text;
  final LookupContext lookupContext;

  /// Tấm đang mở ở 90%.
  final bool isTall;

  /// Hiện câu đang tra trong bảng — khi bảng 90% che bài.
  final bool showSentence;

  /// Nút ✕ ở đầu tấm (bảng nhúng trong màn đọc).
  final VoidCallback? onClose;

  /// Mở từ danh sách chọn từ (trình đọc màn hình): nút "Chọn từ khác".
  final VoidCallback? onBackToWords;

  @override
  State<LookupPanel> createState() => _LookupPanelState();
}

class _LookupPanelState extends State<LookupPanel> {
  final _dictionary = GetIt.instance.get<DictionaryRepository>();
  final _learning = GetIt.instance.get<LearningRepository>();
  final _translation = GetIt.instance.get<TranslationRepository>();
  final _models = GetIt.instance.get<TranslationModelRepository>();
  final _connectivity = GetIt.instance.get<ConnectivityRepository>();
  final _analytics = GetIt.instance.get<AnalyticsRepository>();
  final _audio = PronunciationService.instance;

  LookupResult? _result;
  int _selectedSense = 0;

  /// Đã bấm Lưu trong lần mở bảng này — để hiện "Sẽ gặp lại từ ngày mai"
  /// thay cho dòng "Đã lưu … trước" (UX-007).
  bool _savedInThisSheet = false;
  bool _isSaving = false;

  _TranslationStatus _translationStatus = _TranslationStatus.hidden;
  String? _translationText;

  /// Điều khiển cuộn của phần nội dung bảng tra, để tự cuộn xuống khung bản
  /// dịch khi nó hiện ra ở dưới (bài/nghĩa dài).
  final _scrollController = ScrollController();

  /// Gắn vào [TranslationBox] để cuộn đúng tới nó bằng ensureVisible.
  final _translationKey = GlobalKey();

  StreamSubscription<List<SavedItem>>? _itemsSub;

  bool get _isPhrase => widget.text.trim().contains(RegExp(r'\s'));

  @override
  void initState() {
    super.initState();
    _load();
    // Đang đọc bản dịch của câu này rồi chạm sang từ khác cùng câu: giữ bản
    // dịch đang hiện, không bắt bấm Dịch câu lại (đã có sẵn, không gọi lại).
    final sentence = widget.lookupContext.sentence;
    final shown = _translation.peek(sentence);
    if (shown != null && _openTranslation == sentence.trim()) {
      _translationText = shown;
      _translationStatus = _TranslationStatus.shown;
    }
    // Sổ từ đổi (lưu ở chỗ khác, hoàn tác) thì trạng thái nút đổi theo.
    _itemsSub = _learning.watchItems().skip(1).listen((_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _itemsSub?.cancel();
    _scrollController.dispose();
    // Chỉ dừng tiếng của CHÍNH bảng này. Chạm sang từ khác thì bảng cũ
    // `dispose` sau bảng mới 120 ms (hiệu ứng mờ của AnimatedSwitcher), gọi
    // `stop()` thẳng ở đây sẽ cắt tiếng của từ vừa chạm.
    unawaited(_audio.stopIf(_spokenWord));
    super.dispose();
  }

  /// Từ mà bảng này đã phát, để `dispose` biết có phải tiếng của mình không.
  String? _spokenWord;

  /// Câu có bản dịch đang mở — dùng chung giữa các lần mở bảng (mỗi từ một
  /// bảng mới) để bản dịch không biến mất khi chạm từ khác trong cùng câu.
  static String? _openTranslation;

  /// Tra không được — hiện lời báo đúng loại lỗi kèm Thử lại thay vì để khung
  /// xương mãi. `null` khi không lỗi.
  Object? _lookupError;

  /// Số lần liên tiếp gói từ điển không mở được (mọi bảng tra): Thử lại không
  /// được thì mới khuyên đóng hẳn ứng dụng.
  static int _dictionaryFailures = 0;

  /// Kết quả đã có sẵn (tra trước đó, hoặc tra sẵn lúc ngón tay chạm xuống):
  /// hiện ngay ở khung đầu tiên, không qua khung xương.
  void _load() {
    final cached = _dictionary.peek(widget.text);
    if (cached != null) {
      _result = cached;
      _onResult(cached);

      return;
    }
    _dictionary.lookup(widget.text).then(
      (result) {
        // Bảng đã đóng hoặc đã chuyển sang từ khác: bỏ kết quả cũ.
        if (!mounted) {
          return;
        }
        _dictionaryFailures = 0;
        setState(() => _result = result);
        _onResult(result);
      },
      onError: (Object error) {
        if (error is DictionaryUnavailableException) {
          _dictionaryFailures++;
        }
        if (mounted) {
          setState(() => _lookupError = error);
        }
      },
    );
  }

  /// Từ điển nằm trên máy: không có lỗi mạng. Lần đầu khuyên Thử lại; Thử
  /// lại vẫn lỗi thì khuyên đóng hẳn ứng dụng (mở lại DB từ đầu). Không bảo
  /// "mở lại bài" — việc đó không mở lại từ điển.
  static String _lookupErrorMessage(Object error) {
    if (error is DictionaryUnavailableException) {
      return _dictionaryFailures >= 2
          ? S.current.lookupErrorDictionaryPersistent
          : S.current.lookupErrorDictionary;
    }

    return S.current.lookupError;
  }

  void _retryLookup() {
    setState(() => _lookupError = null);
    _load();
  }

  /// Ghi lịch sử tra (YC-2.12), tự phát âm và gửi sự kiện — đúng một lần mỗi
  /// lần mở bảng.
  void _onResult(LookupResult result) {
    _autoPlay(result);
    unawaited(_learning.recordLookup(
      surface: result.surface,
      lemma: result.entry?.lemma ?? result.surface.toLowerCase(),
      found: result.found,
      articleId: widget.lookupContext.articleId,
    ));
    unawaited(_analytics.track(AnalyticsEvent.wordLookedUp(
      inDictionary: result.found,
      fromProcessText: widget.fromProcessText,
      highlighted: widget.highlighted,
      isPhrase: _isPhrase,
    )));
  }

  SavedItem? get _savedItem {
    final entry = _result?.entry;

    return entry == null ? null : _learning.itemByLemma(entry.lemma);
  }

  bool get _sentenceSaved {
    final item = _savedItem;
    final sentence = widget.lookupContext.sentence.trim();

    return item != null &&
        item.sentences.any((s) => s.sentence.trim() == sentence);
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;

    return AppBottomSheet(
      showGrabHandle: true,
      // Nút ✕ cho người dùng trình đọc màn hình — họ khó vuốt xuống để đóng
      // (Hệ thống thiết kế, "Tra từ bằng trình đọc màn hình"). Người dùng thường
      // đóng bằng vuốt hoặc chạm ra ngoài, không cần thêm một hàng trống.
      titleAction: widget.onClose == null ||
              !(context.screenReaderOn || widget.onBackToWords != null)
          ? null
          : AppIconButton(
              icon: AppIcons.x,
              size: AppSize.iconS,
              color: context.colors.ink2,
              onTap: widget.onClose,
              semanticsLabel: S.current.a11yClose,
            ),
      bottomBar: result == null ? null : _buildButtons(result),
      child: SingleChildScrollView(
        controller: _scrollController,
        child: Semantics(
          container: true,
          label: S.current.lookupA11y(result?.entry?.lemma ?? widget.text),
          child: result == null ? _buildLoading() : _buildBody(result),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.text,
          style: AppType.word.copyWith(color: context.colors.ink),
        ),
        const SizedBox(height: AppSpace.s4),
        if (_lookupError != null)
          InlineNotice.error(
            message: _lookupErrorMessage(_lookupError!),
            action: AppButton.text(
              label: S.current.commonRetry,
              onPressed: _retryLookup,
            ),
          )
        else ...[
          const SkeletonLine(widthFactor: 0.8),
          const SizedBox(height: AppSpace.s2),
          const SkeletonLine(widthFactor: 0.6),
        ],
        const SizedBox(height: AppSpace.s4),
      ],
    );
  }

  Widget _buildBody(LookupResult result) {
    final colors = context.colors;
    final entry = result.entry;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Kéo chọn nhiều từ: đầu bảng ghi cụm đã chọn (LK-01 cụm).
        if (_isPhrase) ...[
          Text(
            S.current.lookupPhrase(result.surface),
            style: AppType.caption.copyWith(color: colors.ink2),
          ),
          const SizedBox(height: AppSpace.s1),
        ],
        if (entry == null)
          Text(result.surface, style: AppType.word.copyWith(color: colors.ink))
        else
          ValueListenableBuilder<String?>(
            valueListenable: _audio.playing,
            builder: (context, playing, _) => LookupHeader(
              word: entry.lemma,
              ipa: entry.ipa.isEmpty ? null : entry.ipa,
              formLine: GaplaiFormat.formLine(result),
              audioState: playing == entry.lemma
                  ? AudioButtonState.playing
                  : AudioButtonState.ready,
              audioSemanticsLabel: S.current.a11yPlay(entry.lemma),
              onPlay: () => _play(entry.lemma),
              backToWordsLabel:
                  widget.onBackToWords == null ? null : S.current.srBackToWords,
              onBackToWords: widget.onBackToWords,
            ),
          ),
        if (widget.showSentence) ...[
          const SizedBox(height: AppSpace.s3),
          Text(
            widget.lookupContext.sentence,
            style: AppType.readSmall.copyWith(color: colors.ink2),
          ),
        ],
        const SizedBox(height: AppSpace.s4),
        if (entry == null)
          ..._buildNotFound(result)
        else
          ..._buildSenses(entry),
        if (_translationStatus != _TranslationStatus.hidden) ...[
          const SizedBox(height: AppSpace.s3),
          TranslationBox(
            key: _translationKey,
            // Tạm ẩn dòng "Dịch trên máy bằng ML Kit" theo yêu cầu. Bật lại
            // bằng: creditLabel: S.current.lookupMlKitCredit (YC-3.7).
            translation: _translationStatus == _TranslationStatus.shown
                ? _translationText
                : null,
            loadingLabel: switch (_translationStatus) {
              _TranslationStatus.loading => S.current.lookupTranslating,
              // ML Kit không báo tiến độ tải: chỉ nói đang tải.
              _TranslationStatus.modelLoading => S.current.lookupModelLoading,
              _ => null,
            },
            errorMessage: switch (_translationStatus) {
              _TranslationStatus.failed => S.current.lookupTranslateError,
              _TranslationStatus.offline => S.current.lookupTranslateOffline,
              _ => null,
            },
            retryLabel: S.current.commonRetry,
            onRetry: _translate,
          ),
        ],
        if (entry != null) ..._buildSavedNote(),
        if (widget.linkUrl != null) ...[
          const SizedBox(height: AppSpace.s2),
          AppButton.text(
            label: S.current.lookupOpenLink,
            icon: AppIcons.ext,
            onPressed: _openLink,
          ),
        ],
        const SizedBox(height: AppSpace.s2),
      ],
    );
  }

  /// Mở liên kết bằng trình duyệt của máy; không tự mở bài trong ứng dụng.
  Future<void> _openLink() async {
    final uri = Uri.tryParse(widget.linkUrl ?? '');
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  List<Widget> _buildNotFound(LookupResult result) {
    final colors = context.colors;
    final String message;
    if (_isPhrase) {
      message = S.current.lookupPhraseMissing;
    } else if (result.mayBeProperNoun) {
      message = S.current.lookupProperNoun;
    } else {
      message = S.current.lookupNotInDict;
    }

    return [
      // Nói lý do và việc nên làm, không xin lỗi; không đoán từ gốc.
      Text(message, style: AppType.bodyS.copyWith(color: colors.ink)),
      const SizedBox(height: AppSpace.s1),
      Text(
        S.current.lookupNotInDictHint,
        style: AppType.callout.copyWith(color: colors.ink2),
      ),
    ];
  }

  /// Nghĩa hiện trong bảng, đã xếp theo câu đang đọc (nếu có nghĩa có cấu
  /// trúc). Nghĩa đầu là nghĩa chọn sẵn khi Lưu.
  List<_SenseView>? _senseViews;
  bool _senseRankConfident = false;
  bool _showAllSenses = false;

  static const int _sensesShown = 6;

  List<_SenseView> _sensesOf(DictionaryEntry entry) {
    final cached = _senseViews;
    if (cached != null) {
      return cached;
    }
    if (entry.senseDetails.isEmpty) {
      return _senseViews = [
        for (var i = 0; i < entry.senses.length; i++)
          _SenseView(
            gloss: entry.senses[i],
            pos: entry.partOfSpeech,
            example: i == 0 && entry.example.isNotEmpty ? entry.example : null,
          ),
      ];
    }
    final ranking = const SenseRanker().rank(
      senses: entry.senseDetails,
      sentence: widget.lookupContext.sentence,
      surface: _result?.surface ?? widget.text,
      // Nghĩa phổ thông của gói hiện có làm tín hiệu ưu tiên.
      preferred: entry.senses.join('; '),
    );
    _senseRankConfident = ranking.confident;
    final topPos = ranking.ranked.first.sense.pos;

    return _senseViews = [
      for (final r in ranking.ranked)
        _SenseView(
          gloss: r.sense.pos.isEmpty || r.sense.pos == topPos
              ? r.sense.text
              : '(${GaplaiFormat.partOfSpeech(r.sense.pos)}) ${r.sense.text}',
          saveText: r.sense.text,
          pos: r.sense.pos,
          example: r.sense.examples.isEmpty ? null : r.sense.examples.first.en,
        ),
    ];
  }

  String _savedSense(DictionaryEntry entry) {
    final senses = _sensesOf(entry);
    if (senses.isEmpty) {
      return '';
    }

    return senses[_selectedSense.clamp(0, senses.length - 1)].saveText;
  }

  List<Widget> _buildSenses(DictionaryEntry entry) {
    final senses = _sensesOf(entry);
    final shown = _showAllSenses || senses.length <= _sensesShown + 1
        ? senses
        : senses.take(_sensesShown).toList();
    final topPos = senses.isEmpty ? entry.partOfSpeech : senses.first.pos;

    return [
      if (entry.isPhrase) ...[
        AppTag(label: S.current.vocabPhraseTag),
        const SizedBox(height: AppSpace.s2),
      ],
      if (topPos.isNotEmpty) ...[
        AppOverline(label: GaplaiFormat.partOfSpeech(topPos)),
        const SizedBox(height: AppSpace.s1),
      ],
      // Chỉ gợi ý khi bộ xếp có bằng chứng từ chính câu; không khẳng định.
      if (_senseRankConfident) ...[
        Text(
          S.current.lookupSenseRanked,
          style: AppType.caption.copyWith(color: context.colors.ink2),
        ),
        const SizedBox(height: AppSpace.s1),
      ],
      Semantics(
        label: S.current.lookupSensesA11y,
        child: Column(
          children: [
            for (var i = 0; i < shown.length; i++)
              SenseRow(
                gloss: shown[i].gloss,
                example: shown[i].example,
                isSelected: i == _selectedSense,
                onTap: () => setState(() => _selectedSense = i),
              ),
          ],
        ),
      ),
      if (shown.length < senses.length)
        AppButton.text(
          label: S.current.lookupMoreSenses(senses.length - shown.length),
          onPressed: () => setState(() => _showAllSenses = true),
        ),
    ];
  }

  /// Dòng nói trạng thái lưu, đặt dưới phần nghĩa.
  List<Widget> _buildSavedNote() {
    if (_savedInThisSheet) {
      return const [];
    }
    final item = _savedItem;
    if (item == null) {
      return const [];
    }
    final colors = context.colors;
    final text = _sentenceSaved
        ? S.current.lookupSavedAgoSentences(
            GaplaiFormat.ago(item.createdAt, DateTime.now()),
            item.sentences.length,
          )
        : S.current.lookupOtherSentence;

    return [
      const SizedBox(height: AppSpace.s3),
      Text(text, style: AppType.caption.copyWith(color: colors.ink2)),
    ];
  }

  Widget _buildButtons(LookupResult result) {
    final translateLabel = _translationStatus == _TranslationStatus.shown
        ? S.current.lookupHideTranslation
        : (_isPhrase && !result.found
            ? S.current.lookupTranslateSelection
            : S.current.commonTranslate);

    // Không có mục từ điển: không có nút Lưu; Dịch thành nút đặc.
    if (!result.found) {
      return AppButton.primary(
        label: translateLabel,
        onPressed: _toggleTranslation,
        isExpanded: true,
      );
    }

    final saved = _sentenceSaved;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_savedInThisSheet && saved) ...[
          SavedHint(message: S.current.lookupJustSaved),
          const SizedBox(height: AppSpace.s2),
        ],
        AppButtonBar(
          secondary: AppButton.secondary(
            label: translateLabel,
            onPressed: _toggleTranslation,
            isExpanded: true,
          ),
          primary: AppButton(
            label: saved ? S.current.lookupSaved : S.current.lookupSave,
            variant:
                saved ? AppButtonVariant.neutral : AppButtonVariant.primary,
            icon: saved ? AppIcons.check : null,
            isExpanded: true,
            semanticsLabel: saved ? S.current.lookupSavedA11yHint : null,
            onPressed: () => _toggleSave(result),
          ),
        ),
      ],
    );
  }

  Future<void> _toggleSave(LookupResult result) async {
    final entry = result.entry;
    if (entry == null || _isSaving) {
      return;
    }
    _isSaving = true;
    final ctx = widget.lookupContext;
    try {
      if (_sentenceSaved) {
        await _learning.unsave(lemma: entry.lemma, sentence: ctx.sentence);
        if (mounted) {
          setState(() => _savedInThisSheet = false);
        }
      } else {
        final outcome = await _learning.save(
          entry: entry,
          surface: result.surface,
          sentence: ctx.sentence,
          sense: _savedSense(entry),
          articleId: ctx.articleId,
          articleTitle: ctx.articleTitle,
          articleUrl: ctx.articleUrl,
        );
        // Bỏ lưu hay lưu trùng câu: không có sự kiện (events.json).
        if (outcome != SaveOutcome.alreadySaved) {
          unawaited(_analytics.track(AnalyticsEvent.itemSaved(
            newItem: outcome == SaveOutcome.newItem,
            isPhrase: entry.isPhrase,
            senseChanged: _selectedSense != 0,
          )));
        }
        if (mounted) {
          setState(() => _savedInThisSheet = true);
        }
      }
    } finally {
      _isSaving = false;
    }
  }

  void _toggleTranslation() {
    switch (_translationStatus) {
      case _TranslationStatus.shown:
        // Người dùng chủ động ẩn: các từ sau trong câu không tự hiện lại.
        _openTranslation = null;
        setState(() => _translationStatus = _TranslationStatus.hidden);
      case _TranslationStatus.loading:
      case _TranslationStatus.modelLoading:
        // Bấm Dịch câu lần nữa trong lúc dịch không làm gì.
        break;
      case _TranslationStatus.hidden:
      case _TranslationStatus.failed:
      case _TranslationStatus.offline:
        _translate();
    }
  }

  /// Dịch câu (hoặc đoạn đã chọn) — YC-3.1. Lỗi nằm trong khung bản dịch,
  /// không làm hỏng phần nghĩa; Lưu vẫn dùng được (YC-3.5).
  Future<void> _translate() async {
    setState(() => _translationStatus = _TranslationStatus.loading);
    // Cuộn tới khung "Đang dịch câu…" ngay, để người dùng thấy phản hồi;
    // khi có bản dịch thật (dài hơn) sẽ cuộn lại một lần nữa.
    _revealTranslation();
    final text = _isPhrase && !(_result?.found ?? false)
        ? widget.text
        : widget.lookupContext.sentence;
    var result = await _translation.translate(text);
    if (result.failure == TranslationFailure.modelMissing) {
      // Chưa có bộ dịch trên máy: tải (Wi-Fi) hoặc hỏi (dữ liệu di động),
      // rồi dịch tiếp — người dùng không phải bấm lại.
      final ready = await _ensureModel();
      if (!mounted) {
        return;
      }
      if (ready == null) {
        // "Để sau": đóng khung bản dịch, không báo lỗi.
        setState(() => _translationStatus = _TranslationStatus.hidden);

        return;
      }
      if (!ready) {
        setState(() => _translationStatus = _TranslationStatus.failed);

        return;
      }
      setState(() => _translationStatus = _TranslationStatus.loading);
      result = await _translation.translate(text);
    }
    unawaited(_analytics.track(
      AnalyticsEvent.sentenceTranslated(failure: result.failure),
    ));
    if (!mounted) {
      return;
    }
    setState(() {
      if (result.isSuccess) {
        _translationText = result.text;
        _translationStatus = _TranslationStatus.shown;
        if (text == widget.lookupContext.sentence) {
          _openTranslation = text.trim();
        }
      } else {
        _translationStatus = result.failure == TranslationFailure.offlineNoModel
            ? _TranslationStatus.offline
            : _TranslationStatus.failed;
      }
    });
    // Bài/nghĩa dài thì khung bản dịch nằm dưới tầm nhìn: cuộn tới nó.
    _revealTranslation();
  }

  /// Cuộn phần nội dung xuống để lộ khung bản dịch sau khi nó được dựng.
  ///
  /// Dùng ensureVisible với alignment 1.0 (đưa đáy khung lên sát đáy vùng
  /// nhìn) để thấy trọn bản dịch. Chạy sau một frame vì khung vừa mới thêm
  /// vào cây nên chưa có kích thước.
  void _revealTranslation() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _translationKey.currentContext;
      if (!mounted || target == null) {
        return;
      }
      Scrollable.ensureVisible(
        target,
        alignment: 1,
        duration: context.motion(AppMotion.base),
        curve: AppMotion.decelerate,
      );
    });
  }

  /// YC-3.3: Wi-Fi → tải không hỏi; dữ liệu di động → hỏi trước (LK-03).
  /// Trả `true` khi bộ dịch sẵn sàng, `false` khi tải lỗi, `null` khi người
  /// dùng chọn "Để sau".
  Future<bool?> _ensureModel() async {
    var unmetered = false;
    try {
      unmetered = await _connectivity.isOnUnmeteredNetwork();
    } catch (_) {
      // Không biết loại mạng: hỏi cho chắc.
    }
    if (!unmetered) {
      if (!mounted) {
        return null;
      }
      // Đang hỏi thì chưa dịch: không để vòng "Đang dịch câu…" quay sau hộp
      // thoại.
      setState(() => _translationStatus = _TranslationStatus.hidden);
      final accepted = await AppDialog.show<bool>(
        context: context,
        builder: (_) => const DownloadModelDialog(),
      );
      if (accepted != true) {
        return null;
      }
    }
    if (mounted) {
      setState(() => _translationStatus = _TranslationStatus.modelLoading);
    }
    final state = await _models.download(unmeteredOnly: unmetered);

    return state == TranslationModelState.ready;
  }

  Future<void> _play(String word) async {
    _spokenWord = word;
    final outcome = await _audio.toggle(word);
    if (outcome == SpeakResult.noVoice) {
      AppFeedback.instance.showToast(S.current.audioNoVoice);
    }
  }

  /// Phát âm ngay khi tra ra từ, không chờ bấm nút.
  ///
  /// Chỉ phát khi có mục từ điển: phát đúng dạng gốc mà nút phát âm cũng phát
  /// ([DictionaryEntry.lemma]), không phải chữ thô người dùng chạm. Từ chưa có
  /// trong từ điển thì không có gì để phát, và màn đó cũng không có nút phát âm.
  void _autoPlay(LookupResult result) {
    final entry = result.entry;
    if (!widget.autoPlay || entry == null) {
      return;
    }

    // Trình đọc màn hình đang đọc nội dung bảng tra: thêm giọng TTS nữa là
    // chồng tiếng, người dùng không nghe được cả hai. Nút phát âm vẫn dùng
    // được như thường.
    //
    // Đọc cờ từ `platformDispatcher` chứ không qua `MediaQuery`, vì hàm này
    // chạy được từ `initState` (đường kết quả đã có sẵn trong cache).
    final accessibility =
        WidgetsBinding.instance.platformDispatcher.accessibilityFeatures;
    if (accessibility.accessibleNavigation) {
      return;
    }

    // Máy chưa có giọng tiếng Anh thì im lặng: chỗ báo `audioNoVoice` là nút
    // phát âm. Tự phát mà bật toast thì mỗi lần chạm một từ lại hiện thông báo.
    _spokenWord = entry.lemma;
    unawaited(_audio.speak(entry.lemma, reportEvent: false));
  }
}

/// LK-01 · chế độ chọn từ bằng trình đọc màn hình
///
/// Hệ thống thiết kế 0.3.1, mục "Tra từ bằng trình đọc màn hình":
///
/// > Chạm hai lần: mở bảng tra ở 90%, chế độ chọn từ. Tiêu đề "Chọn từ cần
/// > tra", dưới là câu đầu của đoạn để định hướng, rồi các viên chữ theo thứ
/// > tự xuất hiện: mỗi từ một lần, bỏ dấu câu, bỏ khối mã. Viên cao 40, cách
/// > nhau 8 (vùng chạm 48). Đầu bảng có nút ✕ (Đóng).
/// Một nghĩa trong bảng tra.
class _SenseView {
  const _SenseView({
    required this.gloss,
    required this.pos,
    this.example,
    String? saveText,
  }) : saveText = saveText ?? gloss;

  /// Chữ hiển thị (có thể kèm từ loại khi khác nghĩa đầu).
  final String gloss;

  /// Chữ lưu vào Sổ từ (không kèm nhãn từ loại).
  final String saveText;
  final String pos;
  final String? example;
}

class LookupWordPickerSheet extends StatelessWidget {
  const LookupWordPickerSheet({
    required this.sentence,
    required this.words,
    required this.savedWords,
    required this.onPick,
    super.key,
  });

  /// Câu đầu của đoạn, để định hướng.
  final String sentence;

  final List<String> words;

  /// Các từ trong đoạn đang được tô (đã lưu).
  final Set<String> savedWords;

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppBottomSheet(
      title: S.current.lk2ChooseWord,
      titleAction: AppIconButton(
        icon: AppIcons.x,
        color: colors.ink2,
        onTap: () => Navigator.of(context).pop(),
        semanticsLabel: S.current.a11yClose,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              sentence,
              style: AppType.readSmall.copyWith(color: colors.ink2),
            ),
            const SizedBox(height: AppSpace.s4),
            Wrap(
              spacing: AppSpace.s2,
              runSpacing: AppSpace.s2,
              children: [
                for (final word in words)
                  AppChoiceChip(
                    label: word,
                    isSaved: savedWords.contains(word.toLowerCase()),
                    semanticsLabel: savedWords.contains(word.toLowerCase())
                        ? S.current.srSavedChip(word)
                        : null,
                    onTap: () => onPick(word),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.s4),
          ],
        ),
      ),
    );
  }
}
