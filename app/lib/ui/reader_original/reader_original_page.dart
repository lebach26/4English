import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:resources/resources.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../app.dart';
import '../../gaplai/original_page.dart';
import '../../gaplai/webview_reader.dart';
import '../popups/lookup_sheet_view.dart';
import 'bloc/reader_original_bloc.dart';
import 'bloc/reader_original_event.dart';

/// RD-02 · Đọc trang gốc
///
/// High-fidelity 0.8, RD-02:
///
/// > Chữ "Trang gốc" cạnh tên miền; tiến độ là ước lượng nên vạch mờ hơn
/// > (YC-10.2). Dải thông báo nói rõ hạn chế, đóng được. Trang hiển thị nguyên
/// > bản, kể cả quảng cáo. Chọn chữ mở menu có "Tra từ" đứng đầu, rồi mở bảng
/// > tra như thường.
///
/// Menu chọn chữ của WebView không thêm mục được, nên "Tra từ" là nút nổi hiện
/// ngay khi có chữ đang chọn (YC-1.6: vẫn tra được bằng cách chọn chữ). Ở trang
/// gốc Bản 0 không tô từ đã lưu (YC-2.10).
@RoutePage()
class ReaderOriginalPage extends StatefulWidget {
  const ReaderOriginalPage({required this.articleId, super.key});

  final String articleId;

  @override
  State<ReaderOriginalPage> createState() => _ReaderOriginalPageState();
}

class _ReaderOriginalPageState
    extends BasePageState<ReaderOriginalPage, ReaderOriginalBloc> {
  final _articles = GetIt.instance.get<ArticleRepository>();
  final _analytics = GetIt.instance.get<AnalyticsRepository>();
  final _webViewReader = WebViewReader();

  /// Bài tách được từ trang đang hiện — có thì mời chuyển sang chế độ đọc.
  ExtractedArticle? _readable;
  bool _checking = false;

  bool _showBanner = true;
  OriginalPageSession? _session;
  StreamSubscription<OriginalPageMessage>? _sub;

  /// Chữ đang chọn trong trang; `null` khi không chọn gì.
  SelectionMessage? _selection;
  double _progress = 0;
  double _position = 0;
  double _farthest = 0;

  Article? get _article => _articles.byId(widget.articleId);

  @override
  void initState() {
    super.initState();
    bloc.add(const ReaderOriginalPageInitiated());
    final article = _article;
    if (article == null) {
      return;
    }
    _farthest = article.progress;
    _position = article.position;
    _progress = article.progress;
    final session = OriginalPageSession.obtain(article.id, article.url);
    _session = session;
    _sub = session.messages.listen(_onMessage);
    // Mỗi lần trang tải xong (kể cả sau khi người dùng tự qua thử thách ở
    // trang này): thử chế độ đọc từ chính trang đang hiện.
    session.pageLoads.addListener(_checkReadable);
    session.loaded.future.then((_) => _checkReadable());
    // Mở lại đúng vị trí đọc (YC-1.8) khi trang đã tải.
    session.loaded.future.then((_) {
      if (mounted && _position > 0) {
        session.scrollTo(_position);
      }
    });
  }

  @override
  void dispose() {
    _session?.pageLoads.removeListener(_checkReadable);
    _sub?.cancel();
    _articles.updateProgress(
      widget.articleId,
      position: _position,
      farthest: _farthest,
    );
    OriginalPageSession.release(widget.articleId);
    super.dispose();
  }

  Future<void> _checkReadable() async {
    final session = _session;
    if (session == null || _checking || _readable != null) {
      return;
    }
    _checking = true;
    try {
      final result = await _webViewReader.extract(session);
      if (mounted && result is ContentExtracted) {
        setState(() => _readable = result.article);
      }
    } finally {
      _checking = false;
    }
  }

  /// Người dùng chọn chuyển: ghi phần chữ (giữ vị trí, tiến độ) rồi mở RD-01.
  Future<void> _switchToReader() async {
    final extracted = _readable;
    final article = _article;
    if (extracted == null || article == null) {
      return;
    }
    final title = extracted.title.trim();
    await _articles.saveContent(article.copyWith(
      title: title.isEmpty ? null : title,
      paragraphs: extracted.paragraphs,
      blocks: extracted.blocks,
      links: extracted.links,
      display: ArticleDisplay.reader,
      lastReadAt: DateTime.now(),
    ));
    if (mounted) {
      unawaited(navigator.replace(
        AppRouteInfo.reader(articleId: widget.articleId),
      ));
    }
  }

  void _onMessage(OriginalPageMessage message) {
    switch (message) {
      case SelectionMessage():
        setState(() => _selection = message.text.isEmpty ? null : message);
      case ScrollMessage():
        _position = message.position.clamp(0.0, 1.0);
        if (message.reached > _farthest) {
          _farthest = message.reached.clamp(0.0, 1.0);
        }
        setState(() => _progress = message.reached.clamp(0.0, 1.0));
        // Tiến độ ở trang gốc là ước lượng theo vị trí cuộn (YC-10.2).
        _articles
            .updateProgress(
          widget.articleId,
          position: _position,
          farthest: _farthest,
        )
            .then((becameDone) {
          if (becameDone) {
            _analytics.track(AnalyticsEvent.articleFinished(
              display: ArticleDisplay.original,
              markedDone: false,
            ));
          }
        });
    }
  }

  @override
  Widget buildPage(BuildContext context) {
    final colors = context.colors;
    final article = _article;
    final session = _session;

    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              leading: AppIconButton(
                icon: AppIcons.back,
                onTap: () => navigator.pop(),
                semanticsLabel: S.current.a11yBack,
              ),
              title: S.current.originalSource(article?.domain ?? ''),
              actions: [
                AppIconButton(
                  icon: AppIcons.ext,
                  onTap: article == null ? null : () => _openExternal(article),
                  semanticsLabel: S.current.originalExternalA11y,
                ),
              ],
            ),
            // Tiến độ là ước lượng nên vạch mờ hơn.
            ReadingProgress(progress: _progress, isEstimate: true),
            if (_readable != null)
              AppGutter(
                vertical: AppSpace.s2,
                child: InlineNotice.info(
                  message: S.current.originalReaderAvailable,
                  icon: AppIcons.book,
                  action: AppButton.text(
                    label: S.current.originalSwitchToReader,
                    onPressed: _switchToReader,
                  ),
                ),
              )
            else if (_showBanner)
              DismissibleBanner(
                message: S.current.originalBanner,
                closeSemanticsLabel: S.current.originalBannerCloseA11y,
                onClose: () => setState(() => _showBanner = false),
              ),
            Expanded(
              child: session == null
                  ? const SizedBox.shrink()
                  : Stack(
                      children: [
                        if (session.isAttached)
                          Positioned.fill(
                            child:
                                WebViewWidget(controller: session.controller),
                          ),
                        Positioned.fill(
                          child: ValueListenableBuilder<bool>(
                            valueListenable: session.failed,
                            builder: (context, failed, _) => failed
                                ? ColoredBox(
                                    color: colors.bg,
                                    child: AppGutter(
                                      vertical: AppSpace.s6,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          InlineNotice.error(
                                            message: S.current.linkErrorOffline,
                                          ),
                                          const SizedBox(height: AppSpace.s5),
                                          AppButton.secondary(
                                            label: S.current.commonRetry,
                                            onPressed: session.retry,
                                            isExpanded: true,
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : const IgnorePointer(child: SizedBox.shrink()),
                          ),
                        ),
                        if (_selection != null)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: AppSpace.s4,
                            child: Center(
                              child: AppButton.primary(
                                label: SystemCopy.selectionLookup,
                                icon: AppIcons.search,
                                onPressed: _lookupSelection,
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _lookupSelection() {
    final selection = _selection;
    final article = _article;
    if (selection == null) {
      return;
    }
    final text = selection.text.length > 80
        ? selection.text.substring(0, 80)
        : selection.text;

    AppBottomSheet.show<void>(
      context: context,
      isLongContent: true,
      builder: (sheetContext) => LookupPanel(
        text: text,
        lookupContext: LookupContext(
          sentence: OriginalPageSession.sentenceFor(text, selection.context),
          articleId: article?.id,
          articleTitle: article?.title,
          articleUrl: article?.url,
        ),
        onClose: () => Navigator.of(sheetContext).pop(),
      ),
    );
  }

  Future<void> _openExternal(Article article) async {
    final uri = Uri.tryParse(article.url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
