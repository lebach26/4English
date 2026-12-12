import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../app.dart';
import '../../../gaplai/original_page.dart';
import '../../../gaplai/webview_reader.dart';
import 'article_opening_event.dart';
import 'article_opening_state.dart';

/// EN-01 · Đang mở bài.
///
/// Bảng chuyển màn (Hệ thống thiết kế 0.3.1):
///
/// 1. Tải trang và tách nội dung chính (YC-1.5). Tách được: ghi phần chữ vào
///    máy (YC-1.9, YC-10.1) rồi thay EN-01 bằng RD-01.
/// 2. Không tách được (cần đăng nhập, quá ngắn, trang lỗi, hết giờ, bị chặn
///    với ứng dụng tự động): tải trang gốc trong WebView. Trang hiện xong thì
///    thử chế độ đọc từ chính trang đó ([WebViewReader]); được thì RD-01,
///    không thì RD-02 (YC-1.6).
/// 3. Không phải trang web (PDF, video, ảnh): báo chưa hỗ trợ (YC-1.7).
/// 4. Mất mạng: báo và cho thử lại.
///
/// EN-01 không nằm lại trong ngăn xếp ở mọi nhánh.
@Injectable()
class ArticleOpeningBloc
    extends BaseBloc<ArticleOpeningEvent, ArticleOpeningState> {
  ArticleOpeningBloc(
    this._articles,
    this._content,
    this._analytics,
    this._connectivity,
  ) : super(ArticleOpeningState()) {
    on<ArticleOpeningPageInitiated>(_onInitiated, transformer: log());
    on<ArticleOpeningRetried>(_onRetried, transformer: log());
    on<ArticleOpeningSkipped>(_onSkipped, transformer: log());
  }

  final ArticleRepository _articles;
  final ArticleContentRepository _content;
  final AnalyticsRepository _analytics;
  final ConnectivityRepository _connectivity;
  final LinkParser _parser = const LinkParser();

  String _articleId = '';
  OpenMethod? _via;
  String _url = '';
  String _domain = '';
  OriginalPageSession? _session;
  Timer? _slowTimer;
  bool _done = false;

  /// Tăng mỗi lần thử: kết quả của lần thử cũ (đã bị Thử lại hoặc "Mở trang
  /// gốc" thay thế) bị bỏ qua.
  int _attempt = 0;

  Future<void> _onInitiated(
    ArticleOpeningPageInitiated event,
    Emitter<ArticleOpeningState> emit,
  ) async {
    _articleId = event.articleId;
    _url = event.url;
    _domain = event.domain;
    _via = OpenMethod.fromWire(event.via);
    emit(state.copyWith(isReopen: _articles.byId(_articleId) != null));
    await _tryReader(emit);
  }

  Future<void> _tryReader(Emitter<ArticleOpeningState> emit) async {
    final attempt = ++_attempt;
    emit(state.copyWith(
      phase: OpeningPhase.reader,
      failure: null,
      isSlow: false,
      unsupportedKind: null,
    ));
    _startSlowTimer(emit);

    final result = await _content.fetch(_url);
    if (attempt != _attempt || _done || emit.isDone) {
      return;
    }

    switch (result) {
      case ContentExtracted(:final article):
        await _openInReader(article);
      case ContentUnsupported(:final kind):
        _slowTimer?.cancel();
        emit(state.copyWith(unsupportedKind: kind, isSlow: false));
      case ContentLoadFailed():
        // Bộ tải của ứng dụng không lấy được trang. Chỉ báo "mất mạng" khi máy
        // thật sự mất mạng; còn mạng thì thử trang gốc — WebView dùng ngăn
        // mạng của hệ điều hành (proxy, DNS của máy) và thường vẫn mở được.
        if (!await _isOnline()) {
          if (attempt == _attempt && !emit.isDone) {
            _slowTimer?.cancel();
            emit(state.copyWith(failure: OpenFailure.offline, isSlow: false));
          }

          return;
        }
        await _openOriginal(emit);
      case ContentNotReadable():
        await _openOriginal(emit);
    }
  }

  Future<void> _openInReader(ExtractedArticle extracted) async {
    _done = true;
    _slowTimer?.cancel();
    final now = DateTime.now();

    // Link chuẩn trang khai báo trùng một bài đã có: mở lại bài đó, không tạo
    // bản ghi mới (YC-10.4, 0.4).
    var id = _articleId;
    final canonical = extracted.canonicalUrl == null
        ? null
        : _parser.parse(extracted.canonicalUrl!);
    if (canonical is ValidLink &&
        canonical.id != id &&
        _articles.byId(id) == null &&
        _articles.byId(canonical.id) != null) {
      id = canonical.id;
    }

    final existing = _articles.byId(id);
    final title = extracted.title.trim();
    await _articles.saveContent(
      (existing ??
              Article(
                id: id,
                url: _url,
                // Bài không có tiêu đề: dùng tên miền (bảng Ca biên).
                title: title.isNotEmpty ? title : _domain,
                domain: _domain,
                origin: _via?.wire,
                firstOpenedAt: now,
                lastReadAt: now,
              ))
          .copyWith(
        title: title.isNotEmpty ? title : null,
        paragraphs: extracted.paragraphs,
        blocks: extracted.blocks,
        links: extracted.links,
        display: ArticleDisplay.reader,
        lastReadAt: now,
      ),
    );
    // RD-01 ghi lần mở và gửi `article_opened` khi nội dung đã hiện.
    unawaited(navigator.replace(
      AppRouteInfo.reader(articleId: id, via: _via?.wire),
    ));
  }

  Future<void> _openOriginal(Emitter<ArticleOpeningState> emit) async {
    final attempt = _attempt;
    emit(state.copyWith(phase: OpeningPhase.original));
    final session = OriginalPageSession.obtain(_articleId, _url);
    _session = session;

    Future<void> onFailed() async {
      if (!session.failed.value || emit.isDone || attempt != _attempt) {
        return;
      }
      _slowTimer?.cancel();
      // Báo đúng nguyên nhân: kết nối không an toàn, mất mạng, hay trang không
      // phản hồi — không gộp mọi lỗi thành "không có mạng".
      final OpenFailure failure;
      if (session.isInsecure) {
        failure = OpenFailure.insecure;
      } else if (!await _isOnline()) {
        failure = OpenFailure.offline;
      } else {
        failure = OpenFailure.unreachable;
      }
      if (!emit.isDone && attempt == _attempt && session.failed.value) {
        emit(state.copyWith(failure: failure, isSlow: false));
      }
    }

    session.failed.addListener(onFailed);
    try {
      await session.loaded.future;
      if (attempt != _attempt) {
        return;
      }
      // Trang đã hiện trong WebView (trình duyệt đã chạy JavaScript của trang,
      // kể cả cổng cookie): thử chế độ đọc từ chính trang đó trước khi mở
      // trang gốc.
      final fromPage =
          await WebViewReader(content: _content).extractAfterChallenge(session);
      if (attempt != _attempt || _done || emit.isDone) {
        return;
      }
      if (fromPage is ContentExtracted) {
        OriginalPageSession.release(_articleId);
        await _openInReader(fromPage.article);

        return;
      }
      await _finishOriginal();
    } finally {
      session.failed.removeListener(onFailed);
    }
  }

  Future<bool> _isOnline() async {
    try {
      return await _connectivity.isOnline();
    } catch (_) {
      // Không hỏi được: coi như còn mạng để thử trang gốc.
      return true;
    }
  }

  void _startSlowTimer(Emitter<ArticleOpeningState> emit) {
    _slowTimer?.cancel();
    // Quá 8 giây thì khung xương đổi thành lời báo (AppMotion).
    _slowTimer = Timer(AppMotion.holdEnterSlowNotice, () {
      if (!emit.isDone && !_done) {
        emit(state.copyWith(isSlow: true));
      }
    });
  }

  Future<void> _onRetried(
    ArticleOpeningRetried event,
    Emitter<ArticleOpeningState> emit,
  ) async {
    if (state.phase == OpeningPhase.original && _session != null) {
      emit(state.copyWith(failure: null, isSlow: false));
      _startSlowTimer(emit);
      await _session?.retry();

      return;
    }
    await _tryReader(emit);
  }

  /// "Mở trang gốc" ở lời báo quá 8 giây: vào RD-02 ngay, trang tải tiếp.
  Future<void> _onSkipped(
    ArticleOpeningSkipped event,
    Emitter<ArticleOpeningState> emit,
  ) async {
    _attempt++;
    _session ??= OriginalPageSession.obtain(_articleId, _url);
    await _finishOriginal();
  }

  Future<void> _finishOriginal() async {
    if (_done) {
      return;
    }
    _done = true;
    _slowTimer?.cancel();
    final now = DateTime.now();
    final title = (await _session?.title())?.trim();
    final existing = _articles.byId(_articleId);
    final opened = await _articles.open(
      existing?.copyWith(
            title: title?.isNotEmpty ?? false ? title : null,
            lastReadAt: now,
            display: ArticleDisplay.original,
          ) ??
          Article(
            id: _articleId,
            url: _url,
            // Bài không có tiêu đề: dùng tên miền (bảng Ca biên).
            title: title?.isNotEmpty ?? false ? title! : _domain,
            domain: _domain,
            display: ArticleDisplay.original,
            // Bài vào ứng dụng bằng cách nào — `method` của lần mở đầu.
            origin: _via?.wire,
            firstOpenedAt: now,
            lastReadAt: now,
          ),
    );
    final via = _via;
    if (via != null) {
      // Trang gốc đã tải xong: nội dung bài đã hiện (events.json).
      await _analytics.track(AnalyticsEvent.articleOpened(
        method: opened.openCount <= 1
            ? (OpenMethod.fromWire(opened.origin) ?? via)
            : via,
        display: ArticleDisplay.original,
        openIndex: opened.openCount,
      ));
    }
    unawaited(navigator.replace(
      AppRouteInfo.readerOriginal(articleId: _articleId),
    ));
  }

  @override
  Future<void> close() {
    _slowTimer?.cancel();
    if (!_done && _articleId.isNotEmpty && _session != null) {
      // Hủy mở bài: bỏ WebView đang tải.
      OriginalPageSession.release(_articleId);
    }

    return super.close();
  }
}
