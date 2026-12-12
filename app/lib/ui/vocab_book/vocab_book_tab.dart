import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:resources/resources.dart';

import '../../app.dart';
import 'bloc/vocab_book_bloc.dart';
import 'bloc/vocab_book_event.dart';
import 'bloc/vocab_book_state.dart';

/// VB-01 · Sổ từ
///
/// Khuôn A — thanh dưới và nút nổi do [MainPage] cung cấp.
///
/// High-fidelity 0.8, VB-01:
///
/// > Không còn nhãn "Ôn hôm nay" trong danh sách: Sổ từ là nơi tra lại, không
/// > phải danh sách việc phải làm. Lịch ôn chỉ hiện ở Hôm nay và trong chi
/// > tiết mục từ.
///
/// - Tìm theo từ, chạy trên máy, có kết quả ngay khi gõ (YC-8.3).
/// - Sắp xếp "Mới nhất" (nhóm nhẹ theo thời điểm lưu) hoặc "A–Z" (không
///   nhóm), như hai viên lọc của prototype; nhớ lựa chọn gần nhất.
/// - Danh sách dựng theo phần nhìn thấy — Sổ từ 5.000 mục (bảng Ca biên).
class VocabBookTab extends StatefulWidget {
  const VocabBookTab({super.key});

  @override
  State<VocabBookTab> createState() => _VocabBookTabState();
}

class _VocabBookTabState extends BasePageState<VocabBookTab, VocabBookBloc> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    bloc.add(const VocabBookPageInitiated());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget buildPage(BuildContext context) {
    return BlocBuilder<VocabBookBloc, VocabBookState>(
      builder: (context, state) {
        if (!state.isLoaded) {
          return const SizedBox.shrink();
        }
        final isEmpty = state.items.isEmpty;
        final rows = Listing.vocab(
          items: state.items,
          sort: state.sort,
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
                      title: S.current.vocabTitle,
                      subtitle: S.current.vocabCount(state.items.length),
                    ),
                    // Không có ô tìm và bộ sắp xếp khi chưa có gì để tìm.
                    if (!isEmpty) ...[
                      const SizedBox(height: AppSpace.s4),
                      AppSearchField(
                        hintText: S.current.vocabSearch,
                        controller: _searchController,
                        isActive: state.query.isNotEmpty,
                        clearSemanticsLabel: S.current.linkClear,
                        onChanged: (value) =>
                            bloc.add(VocabQueryChanged(value)),
                        onClear: () {
                          _searchController.clear();
                          bloc.add(const VocabQueryChanged(''));
                        },
                      ),
                      const SizedBox(height: AppSpace.s3),
                      _SortChips(
                        sort: state.sort,
                        onChanged: (sort) => bloc.add(VocabSortChanged(sort)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (isEmpty)
              const SliverToBoxAdapter(child: AppGutter(child: _EmptyBook()))
            else if (rows.isEmpty)
              SliverToBoxAdapter(
                child: AppGutter(
                  vertical: AppSpace.s6,
                  child: EmptyState(
                    title: S.current.vocabNoResult(state.query.trim()),
                    body: S.current.vocabNoResultHint,
                  ),
                ),
              )
            else
              SliverList.builder(
                itemCount: rows.length,
                itemBuilder: (context, index) => switch (rows[index]) {
                  GroupRow(:final group) => AppGutter(
                      child: AppGroupHeader(
                        label: GaplaiFormat.groupLabel(group),
                      ),
                    ),
                  ItemRow(:final value) => AppGutter(child: _row(value)),
                },
              ),
            // Chỗ trống để nút nổi không che hàng cuối.
            const SliverToBoxAdapter(
              child: SizedBox(height: AppSize.fab + AppSpace.s6),
            ),
          ],
        );
      },
    );
  }

  /// Dòng phụ: nghĩa đã chọn của câu mới nhất · số câu gốc; KHÔNG nhãn đến
  /// hạn (YC-8.7).
  Widget _row(SavedItem item) {
    final sense = item.latestSentence?.sense ?? '';

    return VocabRow(
      word: item.lemma,
      meta: S.current.vocabRowMeta(sense, item.sentences.length),
      phraseTag: item.isPhrase ? S.current.vocabPhraseTag : null,
      onTap: () => navigator.push(AppRouteInfo.entryDetail(itemId: item.id)),
    );
  }
}

/// Sắp xếp "Mới nhất" hoặc "A–Z": hai viên lọc trong nhóm "Sắp xếp", như
/// prototype 0.6.
class _SortChips extends StatelessWidget {
  const _SortChips({required this.sort, required this.onChanged});

  final VocabSort sort;
  final ValueChanged<VocabSort> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: S.current.vocabSortGroupA11y,
      container: true,
      child: Row(
        children: [
          AppFilterChip(
            label: S.current.vocabSortNewest,
            isSelected: sort == VocabSort.newest,
            onTap: () => onChanged(VocabSort.newest),
          ),
          const SizedBox(width: AppSpace.s2),
          AppFilterChip(
            label: S.current.vocabSortAz,
            isSelected: sort == VocabSort.az,
            onTap: () => onChanged(VocabSort.az),
          ),
        ],
      ),
    );
  }
}

/// Sổ từ khi chưa có từ: câu có dấu tô làm hình minh họa bằng chữ, cùng cách
/// với Hôm nay của người mới. Nhiều nhất một nút.
class _EmptyBook extends StatelessWidget {
  const _EmptyBook();

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      illustrationText: SampleArticle.paragraphs[1],
      illustrationHighlight: SampleArticle.coachWord,
      title: S.current.vocabEmptyTitle,
      body: S.current.vocabEmptyBody,
      action: AppButton.secondary(
        label: S.current.commonOpenSample,
        onPressed: () => ArticleLauncher()
            .openById(SampleArticle.id, via: OpenMethod.sample),
      ),
    );
  }
}
