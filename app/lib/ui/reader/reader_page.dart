import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:domain/domain.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:resources/resources.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app.dart';
import '../../gaplai/saved_word_matcher.dart';
import '../popups/display_settings_sheet.dart';
import '../popups/lookup_sheet_view.dart';
import 'bloc/reader_bloc.dart';
import 'bloc/reader_event.dart';
import 'bloc/reader_state.dart';

/// Một yêu cầu mở bảng tra.
class _LookupRequest {
  _LookupRequest({
    required this.text,
    required this.context,
    required this.blockIndex,
    required this.sentence,
    this.word,
    this.range,
    this.fromWordPicker = false,
    this.linkUrl,
  });

  /// Từ nằm trong liên kết: bảng tra có nút "Mở liên kết" (YC-1.5a).
  final String? linkUrl;

  final String text;
  final LookupContext context;
  final int blockIndex;
  final ReaderSentence? sentence;
  final ReaderWord? word;
  final TextRange? range;
  final bool fromWordPicker;

  /// Khóa nội dung: chạm từ khác thì đổi nội dung bằng mờ 120 ms.
  late final Key key = ValueKey('$blockIndex:${word?.start ?? range?.start}');
}

/// RD-01 · Đọc, chế độ đọc
///
/// Khuôn C. High-fidelity 0.8, RD-01:
///
/// > Đọc yên tĩnh; chạm từ để tra mà không mất chỗ đọc; cuối bài thấy những từ
/// > mình đã gặp lại.
///
/// Chuỗi thao tác chạm một từ, theo đúng `openLookup()` của prototype 0.6 và
/// mục "Câu đang tra" của Hệ thống thiết kế 0.3.1:
///
/// 1. Dừng âm thanh đang phát.
/// 2. Câu chứa từ đổi nền sang [AppColors.accentSoft]; từ vừa chạm đổi nền
///    sang [AppColors.hlPressed] (150 ms).
/// 3. Bảng tra trượt lên, dừng ở 52% màn; lớp phủ mờ 10% để vẫn đọc được câu.
/// 4. Bài cuộn sao cho câu đang tra nằm trên mép tấm trượt 16 và không bị
///    thanh trên che (giữ cách mép trên tối thiểu 56).
/// 5. Đóng tấm trượt (chạm ra ngoài hoặc vuốt xuống): bỏ nền câu, bỏ nền từ,
///    bài cuộn về ĐÚNG vị trí trước khi tra (YC-2.9).
///
/// Chạm giữ rồi kéo để chọn nhiều từ (YC-2.1a); thả tay thì tra cả cụm.
///
/// Cuối bài có khoảng trống để câu cuối cũng cuộn lên được, rồi tới khối Xong
/// bài nằm trong dòng chảy của bài — không bật lên che bài.
@RoutePage()
class ReaderPage extends StatefulWidget {
  const ReaderPage({
    required this.articleId,
    this.via,
    this.anchorSentence,
    super.key,
  });

  final String articleId;

  /// Chỗ người dùng mở bài — `method` của `article_opened`.
  final String? via;

  /// Câu gốc cần nhảy tới khi mở từ Chi tiết mục từ (YC-5.3); `null` = mở ở
  /// vị trí đang đọc dở.
  final String? anchorSentence;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends BasePageState<ReaderPage, ReaderBloc>
    with WidgetsBindingObserver {
  /// Tỷ lệ chiều cao tấm trượt — prototype: `.sheet{max-height:52%}` và
  /// `.sheet.tall{max-height:90%}`.
  static const double _sheetRatio = 0.52;
  static const double _sheetRatioTall = 0.9;

  /// Khoảng chừa giữa câu đang tra và mép trên tấm trượt.
  static const double _gapAboveSheet = AppSpace.s4;

  /// Câu đang tra không được lên cao hơn mức này (chỗ của thanh trên).
  static const double _minTopInset = 56;

  /// Lưu tiến độ không dày hơn mức này; kho tự ghi trễ (YC-10.9).
  static const Duration _progressThrottle = Duration(milliseconds: 400);

  final _scrollController = ScrollController();
  final _viewportKey = GlobalKey();
  final _overlayKey = GlobalKey();

  /// Đầu khối Xong bài — mốc "hết phần chữ" để tính tiến độ.
  final _endKey = GlobalKey();

  final _articles = GetIt.instance.get<ArticleRepository>();
  final _dictionary = GetIt.instance.get<DictionaryRepository>();
  final _models = GetIt.instance.get<TranslationModelRepository>();
  final _connectivity = GetIt.instance.get<ConnectivityRepository>();
  final _audio = PronunciationService.instance;

  // --- Bài đã tách câu, tách từ. Dựng lại khi phần chữ đổi.
  List<String>? _parsedParagraphs;
  List<ReaderBlockModel> _blocks = const [];
  List<GlobalKey> _textKeys = const [];

  /// Liên kết theo đơn vị chữ (YC-1.5a).
  Map<int, List<TextLink>> _linksByParagraph = const {};

  /// Recognizer giữ theo đoạn và theo vị trí từ, tạo một lần rồi tái dùng;
  /// tạo trong `build` sẽ rò bộ nhớ khi bài có vài nghìn từ.
  final _recognizers = <int, Map<int, TapGestureRecognizer>>{};

  // --- Dấu tô từ đã lưu (YC-2.10), tính lại khi Sổ từ đổi.
  List<SavedItem>? _matcherItems;
  List<Set<int>> _savedStarts = const [];

  /// Các mục đã lưu từ trước khi mở bài mà xuất hiện trong bài (khối Xong bài).
  Set<String>? _metAtOpen;
  final DateTime _openedAt = DateTime.now();

  // --- Cuộn, tiến độ, thanh trên: không setState cả bài mỗi khung (UX-030).
  final _topBarVisible = ValueNotifier<bool>(true);
  final _progress = ValueNotifier<double>(0);
  double _lastOffset = 0;
  double _farthest = 0;
  double _position = 0;
  DateTime _lastProgressSent = DateTime.fromMillisecondsSinceEpoch(0);
  bool _restored = false;

  // --- Bảng tra.
  _LookupRequest? _request;
  _LookupRequest? _sheetRequest;
  double _offsetBeforeLookup = 0;
  final _sheetDrag = ValueNotifier<double>(0);

  // --- Kéo chọn nhiều từ.
  int? _dragBlock;
  ReaderWord? _dragAnchor;
  TextRange? _dragRange;

  // --- Gợi ý tại chỗ.
  bool _coachDismissedHere = false;
  Rect? _coachRect;

  bool get _isSheetOpen => _request != null;

  @override
  void initState() {
    super.initState();
    bloc.add(ReaderPageInitiated(articleId: widget.articleId, via: widget.via));
    // Mở sẵn gói từ điển để lần chạm từ đầu tiên không phải chờ mở DB.
    unawaited(_dictionary.warmUp().catchError((Object _) {}));
    unawaited(_prepareTranslator());
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _disposeRecognizers();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _topBarVisible.dispose();
    _progress.dispose();
    _sheetDrag.dispose();
    // Giải phóng bộ dịch câu khỏi bộ nhớ khi rời bài (YC-3.8).
    unawaited(_models.release().catchError((Object _) {}));
    _audio.stop();
    // Lưu vị trí cuối cùng khi rời bài (YC-1.8).
    _articles.updateProgress(
      widget.articleId,
      position: _position,
      farthest: _farthest,
    );
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final byWord in _recognizers.values) {
      for (final recognizer in byWord.values) {
        recognizer.dispose();
      }
    }
    _recognizers.clear();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      // Rời màn đọc mà không bấm quay lại: nhớ bài để mở thẳng nếu quay lại
      // trong 30 phút (YC-8.8). Dừng âm thanh khi rời bài (YC-2.8).
      bloc.add(const ReaderResumeMarked(leaving: true));
      _audio.stop();
      _sendProgress(force: true);
    }
  }

  // --------------------------------------------------------------- dữ liệu

  void _prepare(ReaderState state) {
    final article = state.article;
    if (article == null) {
      return;
    }

    if (!identical(_parsedParagraphs, article.paragraphs)) {
      _parsedParagraphs = article.paragraphs;
      _disposeRecognizers();
      _blocks = article.paragraphs.map(ReaderBlockModel.parse).toList();
      _textKeys = List.generate(_blocks.length, (_) => GlobalKey());
      _linksByParagraph = {};
      for (final link in article.links) {
        (_linksByParagraph[link.paragraph] ??= []).add(link);
      }
      _matcherItems = null;
    }

    if (!identical(_matcherItems, state.items)) {
      _matcherItems = state.items;
      final matcher = SavedWordMatcher(state.items);
      _savedStarts = _blocks.map(matcher.savedStartsIn).toList();
      // "Gặp lại N từ đã lưu" chỉ tính các mục có từ trước khi mở bài.
      _metAtOpen ??= SavedWordMatcher(
        state.items.where((i) => i.createdAt.isBefore(_openedAt)),
      ).lemmasIn(_blocks);
    }

    if (!_restored && _blocks.isNotEmpty) {
      _restored = true;
      _position = article.position;
      _farthest = article.progress;
      // Mở từ Chi tiết mục từ: nhảy tới đúng câu gốc thay vì vị trí đang đọc
      // dở (YC-5.3). Không khớp được câu thì rơi về khôi phục vị trí như
      // thường.
      final anchor = _findAnchor(widget.anchorSentence);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => anchor == null ? _restorePosition() : _scrollToAnchor(anchor),
      );
    }
  }

  /// Tìm câu trong bài khớp với [sentence] (câu gốc đã lưu). So khớp theo chữ
  /// đã chuẩn hóa khoảng trắng để chịu được khác biệt nhỏ về định dạng.
  ({int block, ReaderSentence sentence})? _findAnchor(String? sentence) {
    final needle = sentence?.trim();
    if (needle == null || needle.isEmpty) {
      return null;
    }
    final target = _normalize(needle);
    for (var i = 0; i < _blocks.length; i++) {
      for (final s in _blocks[i].sentences) {
        final text = _blocks[i].text.substring(s.start, s.end);
        if (_normalize(text) == target) {
          return (block: i, sentence: s);
        }
      }
    }
    // Không khớp trọn câu: thử câu nào chứa câu gốc (câu gốc có thể đã bị
    // cắt ngắn khi lưu).
    for (var i = 0; i < _blocks.length; i++) {
      for (final s in _blocks[i].sentences) {
        final text = _normalize(_blocks[i].text.substring(s.start, s.end));
        if (text.contains(target) || target.contains(text)) {
          return (block: i, sentence: s);
        }
      }
    }

    return null;
  }

  static String _normalize(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

  /// Cuộn để câu gốc nằm ngay dưới thanh trên (cách mép trên [_minTopInset]).
  void _scrollToAnchor(({int block, ReaderSentence sentence}) anchor) {
    if (!_scrollController.hasClients) {
      return;
    }
    final paragraph =
        _textKeys[anchor.block].currentContext?.findRenderObject();
    final viewport = _viewportKey.currentContext?.findRenderObject();
    if (paragraph is! RenderParagraph || viewport is! RenderBox) {
      return;
    }
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(
        baseOffset: anchor.sentence.start,
        extentOffset: anchor.sentence.end,
      ),
    );
    if (boxes.isEmpty) {
      return;
    }
    final top = paragraph
        .localToGlobal(boxes.first.toRect().topLeft, ancestor: viewport)
        .dy;
    final position = _scrollController.position;
    final target = (position.pixels + top - _minTopInset - AppSpace.s4)
        .clamp(0.0, position.maxScrollExtent);
    _scrollController.jumpTo(target);
    _onScroll();
    _updateCoachRect();
  }

  /// Mở lại đúng đoạn đang đọc (YC-1.8, YC-8.2).
  void _restorePosition() {
    if (!_scrollController.hasClients) {
      return;
    }
    final end = _articleEnd();
    if (end != null && _position > 0) {
      _scrollController.jumpTo(
        (_position * end)
            .clamp(0.0, _scrollController.position.maxScrollExtent),
      );
    }
    _onScroll();
    _updateCoachRect();
  }

  /// Vị trí đầu khối Xong bài trong nội dung cuộn, hoặc `null` khi chưa dựng.
  double? _articleEnd() {
    final end = _endKey.currentContext?.findRenderObject();
    final viewport = _viewportKey.currentContext?.findRenderObject();
    if (end is! RenderBox || viewport is! RenderBox || !end.attached) {
      return null;
    }
    final top = end.localToGlobal(Offset.zero, ancestor: viewport).dy;

    return top + _scrollController.position.pixels;
  }

  void _onScroll() {
    if (!_scrollController.hasClients) {
      return;
    }
    final position = _scrollController.position;
    final end = _articleEnd();
    if (end != null && end > 0) {
      // Vị trí đọc = mép trên màn; tiến độ = mép dưới màn đã tới đâu (YC-10.2).
      // Bài ngắn hơn một màn không tự xong: dùng nút "Đánh dấu đã đọc xong".
      _position = (position.pixels / end).clamp(0.0, 1.0);
      final reached = end <= position.viewportDimension
          ? 0.0
          : ((position.pixels + position.viewportDimension) / end)
              .clamp(0.0, 1.0);
      if (reached > _farthest) {
        _farthest = reached;
      }
      _progress.value = reached;
    }

    // Cuộn xuống thì ẩn thanh trên, cuộn lên thì hiện. Khi bảng tra đang mở
    // thì luôn hiện.
    final goingDown = position.pixels > _lastOffset;
    _lastOffset = position.pixels;
    _topBarVisible.value = _isSheetOpen || !goingDown || position.pixels <= 0;

    if (_coachRect != null) {
      _updateCoachRect();
    }
    _sendProgress();
  }

  void _sendProgress({bool force = false}) {
    final now = DateTime.now();
    if (!force && now.difference(_lastProgressSent) < _progressThrottle) {
      return;
    }
    _lastProgressSent = now;
    bloc.add(ReadingProgressChanged(position: _position, farthest: _farthest));
  }

  // ------------------------------------------------------------------ dựng

  @override
  Widget buildPage(BuildContext context) {
    return BlocBuilder<ReaderBloc, ReaderState>(
      builder: (context, state) {
        _prepare(state);
        final readerColors = _readerColors(context, state.display);

        return Theme(
          data: AppThemes.readerTheme(context, readerColors),
          child: Builder(
            builder: (context) => PopScope(
              // Back khi tấm trượt đang mở: chỉ đóng tấm trượt.
              canPop: !_isSheetOpen,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) {
                  _closeLookup();
                } else {
                  bloc.add(const ReaderResumeMarked(leaving: false));
                }
              },
              child: _buildReader(context, state),
            ),
          ),
        );
      },
    );
  }

  /// Nền đọc theo RD-03; "Theo máy" theo chế độ sáng, tối của hệ thống.
  AppColors _readerColors(BuildContext context, ReaderDisplay display) {
    switch (display.background) {
      case ReaderBackground.system:
        return MediaQuery.platformBrightnessOf(context) == Brightness.dark
            ? AppColors.dark
            : AppColors.light;
      case ReaderBackground.light:
        return AppColors.light;
      case ReaderBackground.sepia:
        return AppColors.sepia;
      case ReaderBackground.dark:
        return AppColors.dark;
    }
  }

  Widget _buildReader(BuildContext context, ReaderState state) {
    final article = state.article;
    final colors = context.colors;
    if (article == null) {
      return Scaffold(backgroundColor: colors.bg);
    }

    final display = state.display;
    final baseStyle = display.font == ReaderFont.sans
        ? AppType.readBody.copyWith(fontFamily: AppType.body.fontFamily)
        : AppType.readBody;
    final bodyStyle = baseStyle.copyWith(
      color: colors.ink,
      fontSize: display.fontSize,
      height: ReaderParagraph.lineHeight,
    );
    final sourceLabel =
        article.isSample ? S.current.sampleSourceName : article.domain;
    final showCoach = article.isSample &&
        !state.coachMarkSeen &&
        !_coachDismissedHere &&
        !_isSheetOpen;

    final content = GestureDetector(
      // Gợi ý tại chỗ tắt khi chạm bất kỳ đâu; không có nút Tiếp. Bảng tra
      // đang mở: chạm chỗ không phải từ thì đóng (chạm từ thì recognizer của
      // từ thắng, đổi sang từ đó).
      onTap: showCoach ? _dismissCoach : (_isSheetOpen ? _closeLookup : null),
      behavior: HitTestBehavior.translucent,
      child: SingleChildScrollView(
        key: _viewportKey,
        controller: _scrollController,
        child: AppGutter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Chừa chỗ cho thanh trên và vạch tiến độ.
              const SizedBox(height: AppSize.topbar + AppSpace.s7),
              ReaderTitle(title: article.title),
              Text(
                S.current.articleMeta(
                  sourceLabel,
                  GaplaiFormat.readingMinutes(article.paragraphs),
                ),
                style: AppType.caption.copyWith(color: colors.ink2),
              ),
              const SizedBox(height: AppSpace.s5),
              for (final block in article.layout)
                _buildContentBlock(
                  block,
                  article,
                  bodyStyle,
                  colors,
                  display,
                  showCoach,
                ),
              const SizedBox(height: AppSpace.s7),
              KeyedSubtree(
                key: _endKey,
                child: _buildFinishBlock(state, article),
              ),
              // Khoảng trống cuối bài cao nửa màn để câu cuối cũng cuộn lên
              // trên mép tấm trượt được (YC-2.9).
              SizedBox(height: MediaQuery.sizeOf(context).height * 0.5),
            ],
          ),
        ),
      ),
    );

    return ValueListenableBuilder<bool>(
      valueListenable: _topBarVisible,
      // Bài là `child` nên không dựng lại khi thanh trên ẩn/hiện.
      child: content,
      builder: (context, topBarVisible, child) => ReaderScaffold(
        isTopBarVisible: topBarVisible,
        topBar: AppTopBar(
          leading: AppIconButton(
            icon: AppIcons.back,
            onTap: _onBack,
            semanticsLabel: S.current.a11yBack,
          ),
          title: sourceLabel,
          actions: [
            AppIconButton(
              icon: AppIcons.aa,
              onTap: _openDisplaySheet,
              semanticsLabel: S.current.readerDisplayA11y,
            ),
          ],
        ),
        progress: ValueListenableBuilder<double>(
          valueListenable: _progress,
          builder: (context, value, _) => ReadingProgress(progress: value),
        ),
        overlay: _buildOverlay(article, showCoach),
        child: child!,
      ),
    );
  }

  /// Một khối của bài theo YC-1.5a. Khối chữ (đoạn, tiêu đề phụ, danh sách,
  /// trích dẫn, ô bảng) dùng chung [_buildParagraph] nên tra, tô, kéo chọn và
  /// trình đọc màn hình chạy như nhau.
  Widget _buildContentBlock(
    ContentBlock block,
    Article article,
    TextStyle bodyStyle,
    AppColors colors,
    ReaderDisplay display,
    bool showCoach,
  ) {
    bool valid(int i) => i >= 0 && i < _blocks.length;
    Widget paragraph(int i, {TextStyle? style, double? fontSize}) =>
        _buildParagraph(
          i,
          style ?? bodyStyle,
          colors,
          fontSize ?? display.fontSize,
          showCoach,
        );

    switch (block.kind) {
      case ContentBlockKind.paragraph:
        return valid(block.paragraph)
            ? paragraph(block.paragraph)
            : const SizedBox.shrink();
      case ContentBlockKind.heading:
        if (!valid(block.paragraph)) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: const EdgeInsets.only(top: AppSpace.s3),
          child: Semantics(
            header: true,
            child: paragraph(
              block.paragraph,
              style: ReaderHeadingStyle.of(bodyStyle),
              fontSize: ReaderHeadingStyle.fontSize,
            ),
          ),
        );
      case ContentBlockKind.listItem:
        return valid(block.paragraph)
            ? ReaderListItem(
                style: bodyStyle,
                ordinal: block.ordinal,
                level: block.level,
                child: paragraph(block.paragraph),
              )
            : const SizedBox.shrink();
      case ContentBlockKind.quote:
        return valid(block.paragraph)
            ? Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s3 + 2),
                child: ReaderQuoteFrame(child: paragraph(block.paragraph)),
              )
            : const SizedBox.shrink();
      case ContentBlockKind.code:
        return ReaderCodeBlock(
          code: block.code,
          semanticsLabel: S.current.codeBlockA11y,
        );
      case ContentBlockKind.table:
        return ReaderTableFrame(
          rows: [
            for (final row in block.rows)
              [for (final i in row) valid(i) ? paragraph(i) : null],
          ],
        );
      case ContentBlockKind.image:
        final src = block.src;

        return src == null
            ? const SizedBox.shrink()
            : ReaderImage(
                src: src,
                aspectRatio: block.aspectRatio,
                caption: block.caption,
                failedLabel: S.current.imageOffline,
              );
      case ContentBlockKind.embed:
        return ReaderEmbedPlaceholder(
          message:
              S.current.embedHidden(GaplaiFormat.embedKind(block.embedKind)),
          openLabel: S.current.embedOpenOriginal,
          onOpen: () => _openOriginalExternally(article),
        );
    }
  }

  /// "Mở trang gốc" của dòng thay cho video, khung nhúng, biểu mẫu: mở bằng
  /// trình duyệt để không ghi đè vị trí đọc ở chế độ đọc (YC-1.8).
  Future<void> _openOriginalExternally(Article article) async {
    final uri = Uri.tryParse(article.url);
    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  /// Liên kết chứa khoảng chữ [start]–[end] của đơn vị chữ [i], nếu có.
  String? _linkAt(int i, int start, int end) {
    for (final link in _linksByParagraph[i] ?? const <TextLink>[]) {
      if (start >= link.start && end <= link.end) {
        return link.href;
      }
    }

    return null;
  }

  Widget _buildParagraph(
    int i,
    TextStyle bodyStyle,
    AppColors colors,
    double fontSize,
    bool showCoach,
  ) {
    final block = _blocks[i];
    final request = _request;
    final isActiveBlock = request?.blockIndex == i;
    final savedStarts = i < _savedStarts.length ? _savedStarts[i] : <int>{};
    final coachWord = showCoach ? _coachWordIn(i) : null;

    // Listener chỉ nghe, không tham gia đấu chạm: không ảnh hưởng tới
    // recognizer của từ, cử chỉ kéo chọn hay cuộn bài.
    return Listener(
      onPointerDown: (e) => _prefetchAt(i, e.position),
      child: _buildParagraphGestures(i, block, bodyStyle, colors, fontSize,
          isActiveBlock, request, savedStarts, coachWord),
    );
  }

  Widget _buildParagraphGestures(
    int i,
    ReaderBlockModel block,
    TextStyle bodyStyle,
    AppColors colors,
    double fontSize,
    bool isActiveBlock,
    _LookupRequest? request,
    Set<int> savedStarts,
    ReaderWord? coachWord,
  ) {
    return GestureDetector(
      // Chạm giữ rồi kéo là chọn nhiều từ (YC-2.1a). Chạm giữ không có hành
      // động nào khác.
      onLongPressStart: (d) => _onDragStart(i, d.globalPosition),
      onLongPressMoveUpdate: (d) => _onDragUpdate(i, d.globalPosition),
      onLongPressEnd: (_) => _onDragEnd(),
      child: ReaderParagraph(
        textKey: _textKeys[i],
        fontSize: fontSize,
        semanticsLabel: _paragraphSemantics(block, savedStarts.length),
        semanticsHint: S.current.srParagraphHint,
        lookupActionLabel: S.current.srLookupAction,
        onLookupInParagraph: () => _openWordPicker(i),
        spans: ReaderText.buildBlock(
          model: block,
          colors: colors,
          style: bodyStyle,
          savedWordStarts: savedStarts,
          activeWord: isActiveBlock ? request!.word : coachWord,
          activeRange: _dragBlock == i
              ? _dragRange
              : (isActiveBlock ? request!.range : null),
          currentSentence: isActiveBlock ? request!.sentence : null,
          recognizerFor: (word) => _recognizerFor(i, word),
          linkRanges: [
            for (final link in _linksByParagraph[i] ?? const <TextLink>[])
              TextRange(start: link.start, end: link.end),
          ],
        ),
      ),
    );
  }

  Widget _buildFinishBlock(ReaderState state, Article article) {
    final now = DateTime.now();
    final met = (_metAtOpen ?? const <String>{}).toList()..sort();
    final newWords = <String>[
      for (final item in state.items)
        if (item.sentences.any(
          (s) => s.articleId == article.id && !s.savedAt.isBefore(_openedAt),
        ))
          if (!met.contains(item.lemma)) item.lemma,
    ];
    final dueCount =
        ReviewSession.buildQueue(items: state.items, now: now).length;
    final hasReview = dueCount > 0;

    // Dấu tích phóng lên đúng lúc bài chuyển sang "Đã đọc xong".
    return FinishBlock(
      key: ValueKey(article.isDone),
      title: article.isDone ? S.current.finTitle : S.current.finTitleEnd,
      isEndOnly: !article.isDone,
      markDoneLabel: article.isDone ? null : S.current.finMarkDone,
      onMarkDone:
          article.isDone ? null : () => bloc.add(const ArticleMarkedDone()),
      metLabel: met.isEmpty ? null : S.current.finMet(met.length),
      metWords: met,
      newLabel: newWords.isEmpty ? null : S.current.finNew(newWords.length),
      newWords: newWords,
      // Có từ đến lượt: "Gặp lại N từ" là nút chính, "Mở bài mới" là nút phụ.
      // Không có: "Mở bài mới" là nút chính, "Về Hôm nay" là nút phụ
      // (YC-10.12).
      reviewLabel: hasReview
          ? S.current.finReview(dueCount, GaplaiFormat.reviewMinutes(dueCount))
          : S.current.finOpenNew,
      onReview: hasReview
          ? () => navigator.push(
                const AppRouteInfo.review(source: 'finish_block'),
              )
          : _openNewArticle,
      secondaryLabel: hasReview ? S.current.finOpenNew : S.current.finHome,
      onSecondary: hasReview ? _openNewArticle : _goHome,
    );
  }

  /// Lớp phủ mờ, gợi ý tại chỗ và bảng tra. Bảng tra giữ trong cùng màn
  /// (không dùng tấm trượt dạng modal) để bài phía sau vẫn cuộn được và trả
  /// lại đúng vị trí khi đóng.
  Widget _buildOverlay(Article article, bool showCoach) {
    final colors = context.colors;
    final height = MediaQuery.sizeOf(context).height *
        (_isSheetTall ? _sheetRatioTall : _sheetRatio);
    final sheetRequest = _sheetRequest;

    return Stack(
      key: _overlayKey,
      children: [
        // Lớp phủ chỉ mờ 10% để vẫn đọc được câu đang tra. Chỉ là hình: chạm
        // xuyên qua xuống bài — chạm một từ khác thì tra ngay từ đó (không
        // phải đóng bảng rồi chạm lại), chạm chỗ trống thì đóng bảng (xử lý ở
        // GestureDetector của bài).
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: _isSheetOpen ? 1 : 0,
              duration: context.motion(
                _isSheetOpen ? AppMotion.sheetIn : AppMotion.sheetOut,
              ),
              curve: _isSheetOpen ? AppMotion.decelerate : AppMotion.accelerate,
              child: ColoredBox(color: colors.scrim),
            ),
          ),
        ),
        if (showCoach && _coachRect != null)
          Positioned(
            left: (_coachRect!.left - AppSpace.s3).clamp(
              AppSize.gutter,
              double.infinity,
            ),
            bottom: MediaQuery.sizeOf(context).height -
                _coachRect!.top +
                AppSpace.s1,
            child: IgnorePointer(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth:
                      MediaQuery.sizeOf(context).width - AppSize.gutter * 2,
                ),
                child: CoachMark(
                  message: S.current.coachTapWord,
                  dismissHint: S.current.coachDismiss,
                ),
              ),
            ),
          ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: height,
          child: AnimatedSlide(
            offset: _isSheetOpen ? Offset.zero : const Offset(0, 1.02),
            duration: context.motion(
              _isSheetOpen ? AppMotion.sheetIn : AppMotion.sheetOut,
            ),
            curve: _isSheetOpen ? AppMotion.decelerate : AppMotion.accelerate,
            child: sheetRequest == null
                ? const SizedBox.shrink()
                : _DraggableSheet(
                    offset: _sheetDrag,
                    height: height,
                    onDismiss: _closeLookup,
                    child: AnimatedSwitcher(
                      // Chạm từ khác khi bảng đang mở: đổi nội dung bằng mờ
                      // 120 ms, không đóng mở lại.
                      duration: AppMotion.reduced,
                      // Bảng phải lấp đầy chiều cao tấm trượt tới mép dưới;
                      // Stack mặc định cho ràng buộc lỏng nên bảng co lại.
                      layoutBuilder: (current, previous) => Stack(
                        fit: StackFit.expand,
                        children: [...previous, if (current != null) current],
                      ),
                      child: LookupPanel(
                        key: sheetRequest.key,
                        text: sheetRequest.text,
                        lookupContext: sheetRequest.context,
                        isTall: _isSheetTall,
                        // Bảng 90% che bài nên câu đang tra hiện trong bảng.
                        showSentence: _isSheetTall,
                        highlighted: _isHighlighted(sheetRequest),
                        linkUrl: sheetRequest.linkUrl,
                        onClose: _closeLookup,
                        onBackToWords: sheetRequest.fromWordPicker
                            ? () {
                                final block = sheetRequest.blockIndex;
                                _closeLookup();
                                _openWordPicker(block);
                              }
                            : null,
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  /// Từ đang tra có đang được tô vì đã lưu không (`word_looked_up`).
  bool _isHighlighted(_LookupRequest request) {
    final start = request.word?.start ?? request.range?.start;
    final starts = request.blockIndex < _savedStarts.length
        ? _savedStarts[request.blockIndex]
        : const <int>{};

    return start != null && starts.contains(start);
  }

  /// Từ hệ số cỡ chữ 1,5 thì tấm trượt mở thẳng ở 90%.
  bool get _isSheetTall =>
      context.isLargeText || (_sheetRequest?.fromWordPicker ?? false);

  // --------------------------------------------------------------- tra từ

  TapGestureRecognizer _recognizerFor(int blockIndex, ReaderWord word) {
    final byWord = _recognizers.putIfAbsent(blockIndex, () => {});

    return byWord.putIfAbsent(
      word.start,
      () => TapGestureRecognizer()
        ..onTap = () {
          _onWordTap(blockIndex, word);
        },
    );
  }

  /// YC-3.3: chưa có bộ dịch câu mà đang dùng Wi-Fi → tải nền, không hỏi;
  /// đến lúc người dùng bấm Dịch câu thì thường đã sẵn sàng.
  Future<void> _prepareTranslator() async {
    try {
      final state = await _models.refresh();
      if (state == TranslationModelState.notDownloaded &&
          await _connectivity.isOnUnmeteredNetwork()) {
        await _models.download(unmeteredOnly: true);
      }
    } catch (_) {
      // Không có ML Kit (desktop, kiểm thử) hoặc mạng lỗi: để bảng tra xử lý
      // khi người dùng bấm Dịch câu.
    }
  }

  /// Tra sẵn từ dưới ngón tay NGAY khi chạm xuống. Không dùng `onTapDown`
  /// của recognizer: nó cố ý chờ 100 ms (kPressTimeout) để phân biệt chạm với
  /// cuộn. Thời gian giữ ngón tay (thường 50–150 ms) đủ để có kết quả trước
  /// khi bảng tra mở lúc nhấc tay. Chạm để cuộn thì phí một lượt tra cục bộ
  /// (rất rẻ, và vào cache).
  void _prefetchAt(int blockIndex, Offset globalPosition) {
    final word = _wordAt(blockIndex, globalPosition);
    if (word != null) {
      _prefetch(word.text);
    }
  }

  void _prefetch(String text) {
    if (_dictionary.peek(text) == null) {
      unawaited(_dictionary.lookup(text).then<void>((_) {}).catchError(
            (Object _) {},
          ));
    }
  }

  LookupContext _contextFor(int blockIndex, ReaderSentence? sentence) {
    final article = bloc.state.article;
    final block = _blocks[blockIndex];

    return LookupContext(
      sentence: sentence == null
          ? block.text
          : block.text.substring(sentence.start, sentence.end).trim(),
      articleId: article?.id,
      articleTitle: article?.title,
      articleUrl: article?.isSample ?? false ? null : article?.url,
    );
  }

  void _onWordTap(int blockIndex, ReaderWord word, {bool fromPicker = false}) {
    // Dừng âm thanh của từ trước ngay (YC-2.8).
    _audio.stop();
    _dismissCoach();
    final sentence = _blocks[blockIndex].sentenceOf(word);
    final request = _LookupRequest(
      text: word.text,
      context: _contextFor(blockIndex, sentence),
      blockIndex: blockIndex,
      sentence: sentence,
      word: word,
      fromWordPicker: fromPicker,
      linkUrl: _linkAt(blockIndex, word.start, word.end),
    );
    _openLookup(request);
  }

  void _openLookup(_LookupRequest request) {
    setState(() {
      if (!_isSheetOpen && _scrollController.hasClients) {
        _offsetBeforeLookup = _scrollController.position.pixels;
      }
      _request = request;
      _sheetRequest = request;
      _sheetDrag.value = 0;
    });
    _topBarVisible.value = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollSentenceIntoView(request.blockIndex, request.sentence);
    });
  }

  void _closeLookup() {
    if (!_isSheetOpen) {
      return;
    }
    _audio.stop();
    setState(() => _request = null);

    // Bài cuộn về đúng vị trí trước khi tra.
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _offsetBeforeLookup.clamp(
          0.0,
          _scrollController.position.maxScrollExtent,
        ),
        duration: context.motion(AppMotion.sheetOut),
        curve: AppMotion.standard,
      );
    }
  }

  /// Cuộn bài sao cho câu đang tra nằm trên mép tấm trượt 16 và không bị thanh
  /// trên che. Công thức lấy từ `openLookup()` của prototype.
  void _scrollSentenceIntoView(int blockIndex, ReaderSentence? sentence) {
    if (sentence == null || !_scrollController.hasClients) {
      return;
    }

    final paragraph = _textKeys[blockIndex].currentContext?.findRenderObject();
    final viewport = _viewportKey.currentContext?.findRenderObject();
    if (paragraph is! RenderParagraph || viewport is! RenderBox) {
      return;
    }

    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: sentence.start, extentOffset: sentence.end),
    );
    if (boxes.isEmpty) {
      return;
    }

    var rect = boxes.first.toRect();
    for (final box in boxes.skip(1)) {
      rect = rect.expandToInclude(box.toRect());
    }

    final top = paragraph.localToGlobal(rect.topLeft, ancestor: viewport).dy;
    final bottom =
        paragraph.localToGlobal(rect.bottomLeft, ancestor: viewport).dy;

    final position = _scrollController.position;
    final sheetHeight = position.viewportDimension *
        (_isSheetTall ? _sheetRatioTall : _sheetRatio);
    final visible = position.viewportDimension - sheetHeight - _gapAboveSheet;

    var delta = 0.0;
    if (bottom > visible) {
      delta = bottom - visible;
    }
    if (top - delta < _minTopInset) {
      delta = top - _minTopInset;
    }
    if (delta == 0) {
      return;
    }

    _scrollController.animateTo(
      (position.pixels + delta).clamp(0.0, position.maxScrollExtent),
      duration: context.motion(AppMotion.sheetIn),
      curve: AppMotion.decelerate,
    );
  }

  // ------------------------------------------------------ kéo chọn nhiều từ

  ReaderWord? _wordAt(int blockIndex, Offset globalPosition) {
    final paragraph = _textKeys[blockIndex].currentContext?.findRenderObject();
    if (paragraph is! RenderParagraph) {
      return null;
    }
    final local = paragraph.globalToLocal(globalPosition);
    final offset = paragraph.getPositionForOffset(local).offset;
    for (final sentence in _blocks[blockIndex].sentences) {
      for (final word in sentence.words) {
        if (offset >= word.start && offset <= word.end) {
          return word;
        }
      }
    }

    return null;
  }

  void _onDragStart(int blockIndex, Offset globalPosition) {
    final word = _wordAt(blockIndex, globalPosition);
    if (word == null) {
      return;
    }
    _audio.stop();
    _dismissCoach();
    setState(() {
      _dragBlock = blockIndex;
      _dragAnchor = word;
      _dragRange = TextRange(start: word.start, end: word.end);
    });
  }

  void _onDragUpdate(int blockIndex, Offset globalPosition) {
    final anchor = _dragAnchor;
    if (anchor == null || _dragBlock != blockIndex) {
      return;
    }
    final word = _wordAt(blockIndex, globalPosition);
    if (word == null) {
      return;
    }
    final start = word.start < anchor.start ? word.start : anchor.start;
    final end = word.end > anchor.end ? word.end : anchor.end;
    if (_dragRange?.start != start || _dragRange?.end != end) {
      setState(() => _dragRange = TextRange(start: start, end: end));
    }
  }

  void _onDragEnd() {
    final blockIndex = _dragBlock;
    final range = _dragRange;
    final anchor = _dragAnchor;
    setState(() {
      _dragBlock = null;
      _dragAnchor = null;
      _dragRange = null;
    });
    if (blockIndex == null || range == null || anchor == null) {
      return;
    }

    final block = _blocks[blockIndex];
    final text = block.text.substring(range.start, range.end);
    final sentence = block.sentenceOf(anchor);
    // Một từ: tra như chạm; nhiều từ: tra cả cụm (YC-2.4).
    if (!text.contains(RegExp(r'\s'))) {
      _onWordTap(blockIndex, anchor);

      return;
    }
    _openLookup(_LookupRequest(
      text: text,
      context: _contextFor(blockIndex, sentence),
      blockIndex: blockIndex,
      sentence: sentence,
      range: range,
      linkUrl: _linkAt(blockIndex, range.start, range.end),
    ));
  }

  // ---------------------------------------------------------- gợi ý tại chỗ

  ReaderWord? _coachWordIn(int blockIndex) {
    for (final sentence in _blocks[blockIndex].sentences) {
      for (final word in sentence.words) {
        if (word.key == SampleArticle.coachWord) {
          return _firstCoachBlock() == blockIndex ? word : null;
        }
      }
    }

    return null;
  }

  int? _firstCoachBlock() {
    for (var i = 0; i < _blocks.length; i++) {
      for (final sentence in _blocks[i].sentences) {
        if (sentence.words.any((w) => w.key == SampleArticle.coachWord)) {
          return i;
        }
      }
    }

    return null;
  }

  /// Neo bong bóng gợi ý vào đúng từ chọn sẵn.
  void _updateCoachRect() {
    final blockIndex = _firstCoachBlock();
    final overlay = _overlayKey.currentContext?.findRenderObject();
    if (blockIndex == null || overlay is! RenderBox) {
      return;
    }
    final word = _coachWordIn(blockIndex);
    final paragraph = _textKeys[blockIndex].currentContext?.findRenderObject();
    if (word == null || paragraph is! RenderParagraph) {
      return;
    }
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: word.start, extentOffset: word.end),
    );
    if (boxes.isEmpty) {
      return;
    }
    final box = boxes.first.toRect();
    final topLeft = paragraph.localToGlobal(box.topLeft, ancestor: overlay);
    final rect = topLeft & box.size;
    if (rect != _coachRect && mounted) {
      setState(() => _coachRect = rect);
    }
  }

  void _dismissCoach() {
    if (_coachDismissedHere) {
      return;
    }
    final article = bloc.state.article;
    if (article != null && article.isSample && !bloc.state.coachMarkSeen) {
      setState(() => _coachDismissedHere = true);
      bloc.add(const CoachMarkDismissed());
    }
  }

  // ------------------------------------------------------------- điều hướng

  /// Back khi tấm trượt đang mở: chỉ đóng tấm trượt, không rời màn.
  void _onBack() {
    if (_isSheetOpen) {
      _closeLookup();

      return;
    }
    bloc.add(const ReaderResumeMarked(leaving: false));
    navigator.pop();
  }

  void _openDisplaySheet() {
    AppBottomSheet.show<void>(
      context: context,
      builder: (_) => const DisplaySettingsSheet(),
    );
  }

  /// "Mở bài mới": về Hôm nay và mở tấm Mở bài.
  void _openNewArticle() {
    bloc.add(const ReaderResumeMarked(leaving: false));
    navigator.popUntilRoot();
    MainActions.instance.requestOpenLinkSheet();
  }

  void _goHome() {
    bloc.add(const ReaderResumeMarked(leaving: false));
    navigator.popUntilRoot();
    MainActions.instance.requestTab(MainActions.tabToday);
  }

  /// Nhãn đoạn cho trình đọc màn hình: chữ của đoạn, thêm số từ đã lưu.
  String _paragraphSemantics(ReaderBlockModel block, int savedCount) {
    if (savedCount == 0) {
      return block.text;
    }

    return '${block.text} ${S.current.srParagraphSaved(savedCount)}';
  }

  /// Chạm hai lần vào đoạn khi bật trình đọc màn hình: mở danh sách viên chữ
  /// của đoạn đó thay vì biến mỗi từ thành một điểm dừng.
  void _openWordPicker(int blockIndex) {
    final block = _blocks[blockIndex];
    final savedStarts = _savedStarts.length > blockIndex
        ? _savedStarts[blockIndex]
        : const <int>{};
    final seen = <String>{};
    final words = <ReaderWord>[];
    final savedKeys = <String>{};

    for (final sentence in block.sentences) {
      for (final word in sentence.words) {
        if (savedStarts.contains(word.start)) {
          savedKeys.add(word.key);
        }
        if (seen.add(word.key)) {
          words.add(word);
        }
      }
    }

    AppBottomSheet.show<void>(
      context: context,
      isLongContent: true,
      builder: (sheetContext) => LookupWordPickerSheet(
        sentence: block.sentences.isEmpty
            ? block.text
            : block.text
                .substring(
                  block.sentences.first.start,
                  block.sentences.first.end,
                )
                .trim(),
        words: words.map((word) => word.text).toList(),
        savedWords: savedKeys,
        onPick: (picked) {
          Navigator.of(sheetContext).pop();
          final word = words.firstWhere((item) => item.text == picked);
          _onWordTap(blockIndex, word, fromPicker: true);
        },
      ),
    );
  }
}

/// Bảng tra kéo được: kéo theo ngón, thả quá 30% chiều cao hoặc vuốt nhanh
/// thì đóng (Hệ thống thiết kế, bảng Chuyển động — "Tấm trượt"; YC-2.9).
class _DraggableSheet extends StatelessWidget {
  const _DraggableSheet({
    required this.offset,
    required this.height,
    required this.onDismiss,
    required this.child,
  });

  final ValueNotifier<double> offset;
  final double height;
  final VoidCallback onDismiss;
  final Widget child;

  static const double _dismissFraction = 0.3;
  static const double _flingVelocity = 700;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onVerticalDragUpdate: (d) =>
          offset.value = (offset.value + d.delta.dy).clamp(0.0, height),
      onVerticalDragEnd: (d) {
        final shouldClose = offset.value > height * _dismissFraction ||
            (d.primaryVelocity ?? 0) > _flingVelocity;
        if (shouldClose) {
          onDismiss();
        }
        offset.value = 0;
      },
      child: ValueListenableBuilder<double>(
        valueListenable: offset,
        child: child,
        builder: (context, value, child) =>
            Transform.translate(offset: Offset(0, value), child: child),
      ),
    );
  }
}
