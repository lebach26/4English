import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:resources/resources.dart';

import '../../app.dart';
import '../popups/article_detail_sheet.dart';
import 'bloc/history_bloc.dart';
import 'bloc/history_event.dart';
import 'bloc/history_state.dart';

/// HS-01 · Lịch sử
///
/// Khuôn A. High-fidelity 0.8, HS-01:
///
/// > Tìm theo tiêu đề hoặc nguồn nằm sau kính lúp; nút ⋯ bên cạnh có "Xóa
/// > toàn bộ lịch sử" (#84). Mặc định xem Tất cả; bộ lọc không kèm số để
/// > không thành "số bài còn nợ". Nhóm theo lần đọc gần nhất. Bài bỏ dở lâu
/// > ngày chỉ trôi xuống, không có nhãn nhắc.
///
/// Bản 0 không có vuốt để xóa (Hệ thống thiết kế, ArticleRow); nút ⋯ của mỗi
/// hàng mở HS-02.
class HistoryTab extends StatefulWidget {
  const HistoryTab({super.key});

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends BasePageState<HistoryTab, HistoryBloc> {
  final _searchController = TextEditingController();
  final _articles = GetIt.instance.get<ArticleRepository>();
  final _launcher = ArticleLauncher();

  @override
  void initState() {
    super.initState();
    bloc.add(const HistoryPageInitiated());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget buildPage(BuildContext context) {
    return BlocBuilder<HistoryBloc, HistoryState>(
      builder: (context, state) {
        if (!state.isLoaded) {
          return const SizedBox.shrink();
        }

        return _buildList(context, state);
      },
    );
  }

  Widget _buildList(BuildContext context, HistoryState state) {
    final colors = context.colors;
    final isEmpty = state.articles.isEmpty;
    final rows = Listing.history(
      articles: state.articles,
      status: state.filter,
      query: state.query,
      now: DateTime.now(),
    );

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: AppGutter(
            vertical: AppSpace.s4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppScreenTitle(
                  title: S.current.historyTitle,
                  subtitle: S.current.historyCount(state.articles.length),
                  // Không còn kính lúp, menu ⋯ và bộ lọc khi chưa có gì để
                  // tìm, lọc hay xóa.
                  action: isEmpty
                      ? null
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppIconButton(
                              icon: AppIcons.search,
                              color: colors.ink2,
                              onTap: () {
                                _searchController.clear();
                                bloc.add(const HistorySearchToggled());
                              },
                              semanticsLabel: S.current.historySearchA11y,
                            ),
                            AppIconButton(
                              icon: AppIcons.more,
                              color: colors.ink2,
                              onTap: () => _openHistoryMenu(state.articles),
                              semanticsLabel: S.current.historyMoreA11y,
                            ),
                          ],
                        ),
                ),
                if (state.isSearching && !isEmpty) ...[
                  const SizedBox(height: AppSpace.s4),
                  AppSearchField(
                    hintText: S.current.historySearchA11y,
                    controller: _searchController,
                    isActive: state.query.isNotEmpty,
                    clearSemanticsLabel: S.current.linkClear,
                    onChanged: (value) => bloc.add(HistoryQueryChanged(value)),
                    onClear: () {
                      _searchController.clear();
                      bloc.add(const HistoryQueryChanged(''));
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
        if (!isEmpty)
          SliverToBoxAdapter(
            child: Semantics(
              label: S.current.historyFilterA11y,
              container: true,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSize.gutter,
                  vertical: AppSpace.s4,
                ),
                child: Row(
                  children: [
                    for (final filter in _filters) ...[
                      if (filter != _filters.first)
                        const SizedBox(width: AppSpace.s2),
                      // Bộ lọc KHÔNG kèm số (YC-10.5, YC-8.7).
                      AppFilterChip(
                        label: _filterLabel(filter),
                        isSelected: state.filter == filter,
                        onTap: () => bloc.add(HistoryFilterChanged(filter)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        if (isEmpty)
          SliverToBoxAdapter(
            child: AppGutter(
              vertical: AppSpace.s6,
              child: EmptyState(
                title: S.current.historyEmptyTitle,
                body: S.current.historyEmptyBody,
              ),
            ),
          )
        else if (rows.isEmpty)
          SliverToBoxAdapter(
            child: AppGutter(
              vertical: AppSpace.s6,
              child: _emptyForFilter(state),
            ),
          )
        else ...[
          SliverList.builder(
            itemCount: rows.length,
            itemBuilder: (context, index) => switch (rows[index]) {
              GroupRow(:final group) => AppGutter(
                  child: AppGroupHeader(label: GaplaiFormat.groupLabel(group)),
                ),
              ItemRow(:final value) => AppGutter(
                  child: _row(value, state.savedCounts[value.id] ?? 0),
                ),
            },
          ),
          SliverToBoxAdapter(
            child: AppGutter(
              vertical: AppSpace.s4,
              child: Text(
                S.current.historyFooter,
                style: AppType.caption.copyWith(color: colors.ink2),
              ),
            ),
          ),
        ],
        const SliverToBoxAdapter(
          child: SizedBox(height: AppSize.fab + AppSpace.s6),
        ),
      ],
    );
  }

  static const List<ArticleStatus?> _filters = [
    null,
    ArticleStatus.reading,
    ArticleStatus.done,
  ];

  String _filterLabel(ArticleStatus? filter) {
    switch (filter) {
      case null:
        return S.current.filterAll;
      case ArticleStatus.reading:
        return S.current.filterReading;
      case ArticleStatus.done:
        return S.current.filterDone;
    }
  }

  Widget _emptyForFilter(HistoryState state) {
    if (state.query.trim().isNotEmpty) {
      return EmptyState(
        title: S.current.vocabNoResult(state.query.trim()),
        body: S.current.historyEmptyBody,
      );
    }
    if (state.filter == ArticleStatus.done) {
      return EmptyState(
        title: S.current.historyEmptyDoneTitle,
        body: S.current.historyEmptyDoneBody,
      );
    }

    return EmptyState(
      title: S.current.historyEmptyReadingTitle,
      body: S.current.historyEmptyReadingBody,
    );
  }

  Widget _row(Article article, int savedCount) {
    final percent = (article.progress * 100).round();
    final isOriginal = article.display == ArticleDisplay.original;

    return ArticleRow(
      domain: article.domain,
      title: article.title,
      meta: S.current.historyRowMeta(article.domain, savedCount),
      progress: article.progress,
      // Phần trăm chỉ ở Lịch sử và Chi tiết bài; trang gốc là ước lượng
      // (YC-10.2).
      progressLabel: isOriginal
          ? S.current.historyPercentEstimate(percent)
          : S.current.historyPercent(percent),
      isDone: article.isDone,
      doneLabel: S.current.filterDone,
      moreSemanticsLabel: S.current.a11yMoreArticle,
      // Chạm một bài: mở lại đúng vị trí đọc (YC-10.6).
      onTap: () => _launcher.openArticle(article, via: OpenMethod.history),
      onMore: () => _openArticleDetail(article, savedCount),
    );
  }

  /// Nút ⋯ trên thanh tiêu đề: một mục duy nhất, chữ đỏ sẫm, dòng phụ nói rõ
  /// từ đã lưu không mất. Chạm là xóa ngay, không hộp thoại, vì có Hoàn tác
  /// (YC-10.8, #84).
  void _openHistoryMenu(List<Article> articles) {
    AppBottomSheet.show<void>(
      context: context,
      builder: (sheetContext) => AppBottomSheet(
        // Tiêu đề + nút ✕ cho lối thoát rõ ràng khi không muốn xóa; chạm ra
        // ngoài tấm vẫn đóng được như mọi tấm trượt.
        title: S.current.historyTitle,
        titleAction: AppIconButton(
          icon: AppIcons.x,
          size: AppSize.iconS,
          color: sheetContext.colors.ink2,
          onTap: () => Navigator.of(sheetContext).pop(),
          semanticsLabel: S.current.a11yClose,
        ),
        child: MenuRow(
          label: S.current.historyClearAll,
          hint: S.current.historyClearAllHint,
          icon: AppIcons.trash,
          isDanger: true,
          onTap: () {
            Navigator.of(sheetContext).pop();
            _clearAll(articles);
          },
        ),
      ),
    );
  }

  Future<void> _clearAll(List<Article> articles) async {
    final snapshot = List.of(articles);
    await _articles.deleteAll();
    if (!mounted) {
      return;
    }
    AppFeedback.instance.showUndo(
      S.current.historyClearedSnack(snapshot.length),
      screenReader: context.screenReaderOn,
      onUndo: () => _articles.restore(snapshot),
      onExpire: () => _articles.purgeLookups({for (final a in snapshot) a.id}),
    );
  }

  void _openArticleDetail(Article article, int savedCount) {
    AppBottomSheet.show<void>(
      context: context,
      isLongContent: true,
      builder: (_) => ArticleDetailSheet(article: article),
    );
  }
}
