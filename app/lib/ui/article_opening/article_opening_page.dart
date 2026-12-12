import 'package:auto_route/auto_route.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:resources/resources.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../app.dart';
import '../../gaplai/original_page.dart';
import 'bloc/article_opening_bloc.dart';
import 'bloc/article_opening_event.dart';
import 'bloc/article_opening_state.dart';

/// EN-01 · Đang mở bài
///
/// High-fidelity 0.8, EN-01:
///
/// > Nút đóng là dấu ✕ vì đây là chế độ tập trung; tên miền ở giữa. Vạch tải
/// > chạy dưới thanh trên, cùng vị trí với vạch tiến độ đọc sắp hiện. Khung
/// > xương có hình tiêu đề và đoạn văn thay vòng xoay: thấy nhanh hơn và biết
/// > bài sẽ hiện thế nào. Một dòng nói đang làm gì. Quá 8 giây thì đổi sang
/// > lời báo kèm nút Thử lại.
@RoutePage()
class ArticleOpeningPage extends StatefulWidget {
  const ArticleOpeningPage({
    required this.url,
    required this.articleId,
    required this.domain,
    this.via,
    super.key,
  });

  final String url;
  final String articleId;
  final String domain;

  /// Cách mở — `method` của `article_opened`.
  final String? via;

  @override
  State<ArticleOpeningPage> createState() => _ArticleOpeningPageState();
}

class _ArticleOpeningPageState
    extends BasePageState<ArticleOpeningPage, ArticleOpeningBloc> {
  @override
  void initState() {
    super.initState();
    bloc.add(ArticleOpeningPageInitiated(
      url: widget.url,
      articleId: widget.articleId,
      domain: widget.domain,
      via: widget.via,
    ));
  }

  @override
  Widget buildPage(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              leading: AppIconButton(
                icon: AppIcons.x,
                onTap: () => navigator.pop(),
                semanticsLabel: S.current.loadingCancelA11y,
              ),
              title: widget.domain,
            ),
            // Vạch tải vẫn chạy khi quá 8 giây: ứng dụng chưa bỏ cuộc.
            const LoadingBar(),
            Expanded(
              child: BlocBuilder<ArticleOpeningBloc, ArticleOpeningState>(
                builder: (context, state) => Stack(
                  children: [
                    // Chỉ khi không tách được nội dung: WebView tải trang gốc
                    // ở phía sau khung xương; RD-02 dùng lại chính WebView này
                    // nên trang không tải hai lần.
                    if (state.phase == OpeningPhase.original &&
                        OriginalPageSession.obtain(widget.articleId, widget.url)
                            .isAttached)
                      Positioned(
                        left: 0,
                        top: 0,
                        width: 1,
                        height: 1,
                        child: Opacity(
                          opacity: 0,
                          child: WebViewWidget(
                            controller: OriginalPageSession.obtain(
                              widget.articleId,
                              widget.url,
                            ).controller,
                          ),
                        ),
                      ),
                    Positioned.fill(
                      child: ColoredBox(
                        color: colors.bg,
                        child: SingleChildScrollView(
                          child: AppGutter(
                            vertical: AppSpace.s6,
                            child: _buildBody(state),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Mở link bằng trình duyệt của máy — lối thoát khi ứng dụng không mở được
  /// trang; trình duyệt tự cảnh báo nếu kết nối không an toàn.
  Future<void> _openInBrowser() async {
    final uri = Uri.tryParse(widget.url);
    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Widget _buildBody(ArticleOpeningState state) {
    final unsupported = state.unsupportedKind;
    if (unsupported != null) {
      // YC-1.7: nói rõ loại nội dung; ✕ ở góc để quay lại.
      return InlineNotice.error(
        message: S.current.linkErrorUnsupported(unsupported),
      );
    }
    final failure = state.failure;
    if (failure != null) {
      return _FailedNotice(
        failure: failure,
        onRetry: () => bloc.add(const ArticleOpeningRetried()),
        onOpenInBrowser: _openInBrowser,
      );
    }
    if (state.isSlow) {
      return _SlowNotice(
        onRetry: () => bloc.add(const ArticleOpeningRetried()),
        onOpenOriginal: () => bloc.add(const ArticleOpeningSkipped()),
      );
    }

    return _Loading(isReopen: state.isReopen);
  }
}

class _Loading extends StatelessWidget {
  const _Loading({required this.isReopen});

  /// Bài đã có trong lịch sử: "Đang mở lại bài…" (YC-10.6).
  final bool isReopen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ReaderSkeleton(),
        const SizedBox(height: AppSpace.s6),
        Semantics(
          liveRegion: true,
          child: Text(
            isReopen ? S.current.loadingReopen : S.current.loadingReader,
            style: AppType.callout.copyWith(color: context.colors.ink2),
          ),
        ),
      ],
    );
  }
}

/// Sau 8 giây khung xương đổi thành lời báo nói rõ chuyện gì và có thể làm gì.
/// Thử lại là nút viền; mở trang gốc là lối dự phòng (YC-1.6).
class _SlowNotice extends StatelessWidget {
  const _SlowNotice({required this.onRetry, required this.onOpenOriginal});

  final VoidCallback onRetry;
  final VoidCallback onOpenOriginal;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          S.current.slowTitle,
          style: AppType.title.copyWith(color: colors.ink),
        ),
        const SizedBox(height: AppSpace.s2),
        Text(
          S.current.slowBody,
          style: AppType.bodyS.copyWith(color: colors.ink2),
        ),
        const SizedBox(height: AppSpace.s5),
        AppButton.secondary(
          label: S.current.commonRetry,
          onPressed: onRetry,
          isExpanded: true,
        ),
        const SizedBox(height: AppSpace.s2),
        AppButton.text(
          label: S.current.slowOpenOriginal,
          onPressed: onOpenOriginal,
        ),
      ],
    );
  }
}

/// Không mở được trang: nói đúng nguyên nhân và việc có thể làm; ✕ ở góc vẫn
/// hủy được.
///
/// - Mất mạng: Thử lại.
/// - Trang không phản hồi, từ chối: Thử lại, hoặc mở bằng trình duyệt.
/// - Kết nối không an toàn: không có Thử lại (thử lại vẫn lỗi); mở bằng
///   trình duyệt để trình duyệt tự cảnh báo người dùng.
class _FailedNotice extends StatelessWidget {
  const _FailedNotice({
    required this.failure,
    required this.onRetry,
    required this.onOpenInBrowser,
  });

  final OpenFailure failure;
  final VoidCallback onRetry;
  final VoidCallback onOpenInBrowser;

  @override
  Widget build(BuildContext context) {
    final message = switch (failure) {
      OpenFailure.offline => S.current.linkErrorOffline,
      OpenFailure.unreachable => S.current.openErrorUnreachable,
      OpenFailure.insecure => S.current.openErrorInsecure,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InlineNotice.error(message: message),
        const SizedBox(height: AppSpace.s5),
        if (failure != OpenFailure.insecure)
          AppButton.secondary(
            label: S.current.commonRetry,
            onPressed: onRetry,
            isExpanded: true,
          ),
        if (failure != OpenFailure.offline) ...[
          const SizedBox(height: AppSpace.s2),
          AppButton.text(
            label: S.current.openErrorInBrowser,
            icon: AppIcons.ext,
            onPressed: onOpenInBrowser,
          ),
        ],
      ],
    );
  }
}
