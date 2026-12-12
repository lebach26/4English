import 'package:auto_route/auto_route.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:resources/resources.dart';

import '../../app.dart';
import 'bloc/review_done_bloc.dart';
import 'bloc/review_done_event.dart';

/// RV-02 · Kết thúc lượt Gặp lại
///
/// High-fidelity 0.8, RV-02:
///
/// > Câu đầu nói điều bạn làm được, gộp số đã ôn và số đã nhớ (YC-5.12). Một
/// > từ đang "thành của bạn": phản hồi cụ thể, không điểm, không huy hiệu. Từ
/// > đã nhớ hiện bằng dấu tô; từ chưa nhớ chỉ ghi lúc gặp lại, giọng bình
/// > thường. Nút chính đưa về bài đang đọc: ôn xong thì đọc, đọc xong thì Gặp
/// > lại.
@RoutePage()
class ReviewDonePage extends StatefulWidget {
  const ReviewDonePage({super.key});

  @override
  State<ReviewDonePage> createState() => _ReviewDonePageState();
}

class _ReviewDonePageState
    extends BasePageState<ReviewDonePage, ReviewDoneBloc> {
  final _learning = GetIt.instance.get<LearningRepository>();
  final _articles = GetIt.instance.get<ArticleRepository>();
  final _flow = ReviewFlow.instance;
  late final ArticleLauncher _launcher = ArticleLauncher();

  @override
  void initState() {
    super.initState();
    bloc.add(const ReviewDonePageInitiated());
    // Hoàn tác thẻ cuối từ màn này đưa lượt về RV-01.
    _flow.isShowingDone = true;
  }

  @override
  void dispose() {
    _flow.isShowingDone = false;
    super.dispose();
  }

  @override
  Widget buildPage(BuildContext context) {
    final colors = context.colors;
    final session = _flow.session;
    final rememberedIds = session?.rememberedItemIds ?? const <String>[];
    final forgotIds = session?.forgotItemIds ?? const <String>[];
    final total = rememberedIds.length + forgotIds.length;
    String lemmaOf(String id) => session?.itemOf(id)?.lemma ?? '';

    // Từ "đang thành của bạn": nhớ liền nhiều lần nhất, từ 2 lần (prototype).
    SavedItem? strongest;
    for (final id in rememberedIds) {
      final item = _learning.itemById(id);
      if (item != null &&
          item.review.streak >= 2 &&
          (strongest == null || item.review.streak > strongest.review.streak)) {
        strongest = item;
      }
    }
    final lead = strongest != null
        ? S.current.rvDoneStreak(strongest.lemma, strongest.review.streak)
        : (rememberedIds.isNotEmpty
            ? S.current.rvDoneAllRemembered
            : S.current.rvDoneNoneRemembered);

    final now = DateTime.now();
    final moreDue =
        ReviewSession.buildQueue(items: _learning.items, now: now).isNotEmpty;
    final continueArticle = _articles.continueCandidate(now);

    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: AppGutter(
                  vertical: AppSpace.s7,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        S.current.rvDoneTitle(rememberedIds.length, total),
                        style: AppType.headline.copyWith(color: colors.ink),
                      ),
                      const SizedBox(height: AppSpace.s3),
                      Text(
                        lead,
                        style: AppType.bodyS.copyWith(color: colors.ink2),
                      ),
                      const SizedBox(height: AppSpace.s5),
                      // Từ đã nhớ hiện bằng dấu tô; từ chưa nhớ là viên thông
                      // tin, giọng bình thường.
                      Wrap(
                        spacing: AppSpace.s2,
                        runSpacing: AppSpace.s2,
                        children: [
                          for (final id in rememberedIds)
                            AppWordChip(label: lemmaOf(id)),
                          for (final id in forgotIds)
                            AppInfoChip(
                              label: S.current.rvDoneForgotChip(lemmaOf(id)),
                            ),
                        ],
                      ),
                      if (continueArticle != null) ...[
                        const SizedBox(height: AppSpace.s7),
                        Text(
                          S.current.rvDoneReadHeader,
                          style: AppType.label.copyWith(color: colors.ink),
                        ),
                        const SizedBox(height: AppSpace.s2),
                        ArticleRow(
                          domain: continueArticle.domain,
                          title: continueArticle.title,
                          meta: continueArticle.domain,
                          progress: continueArticle.progress,
                          moreSemanticsLabel: S.current.a11yMoreArticle,
                          onTap: () => _continueReading(continueArticle),
                          onMore: () => _continueReading(continueArticle),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: AppGutter(
                vertical: AppSpace.s4,
                child: Column(
                  children: [
                    // Thanh Hoàn tác của thẻ cuối nằm trên các nút.
                    const UndoHost(),
                    const SizedBox(height: AppSpace.s2),
                    if (continueArticle != null)
                      AppButton.primary(
                        label: S.current.commonContinue,
                        onPressed: () => _continueReading(continueArticle),
                        isExpanded: true,
                      )
                    else
                      AppButton.primary(
                        label: S.current.rvDoneHome,
                        onPressed: _goHome,
                        isExpanded: true,
                      ),
                    // Còn từ đến lượt thì cho thêm một lượt bằng nút phụ.
                    if (moreDue) ...[
                      const SizedBox(height: AppSpace.s2),
                      AppButton.neutral(
                        label: S.current.rvDoneMore,
                        onPressed: () {
                          AppFeedback.instance.dismissUndo();
                          navigator.replace(
                            const AppRouteInfo.review(source: 'next_round'),
                          );
                        },
                        isExpanded: true,
                      ),
                    ],
                    if (continueArticle != null) ...[
                      const SizedBox(height: AppSpace.s2),
                      AppButton.text(
                        label: S.current.rvDoneHome,
                        onPressed: _goHome,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _continueReading(Article article) {
    AppFeedback.instance.dismissUndo();
    navigator.pop();
    _launcher.openArticle(article, via: OpenMethod.reviewEnd);
  }

  void _goHome() {
    AppFeedback.instance.dismissUndo();
    navigator.popUntilRoot();
    MainActions.instance.requestTab(MainActions.tabToday);
  }
}
