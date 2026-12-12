import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:resources/resources.dart';

import '../../app.dart';
import '../popups/open_link_sheet.dart';
import 'bloc/today_bloc.dart';
import 'bloc/today_event.dart';
import 'bloc/today_state.dart';

/// HM-01 · Hôm nay
///
/// Khuôn A (màn có thanh dưới) — thanh dưới và nút nổi do [MainPage] cung cấp
/// nên tab chỉ dựng phần nội dung.
///
/// High-fidelity 0.8, HM-01:
///
/// > Vào app là đọc tiếp đúng một bài; được mời Gặp lại vài từ cũ.
///
/// Thứ tự trên màn (YC-8.1): tiêu đề + dòng ngày → thẻ Đọc tiếp (đúng một bài,
/// YC-8.9) hoặc lời mời mở bài → khối Gặp lại (lời mời, không phải việc phải
/// làm) → ô dán link khi "Mở bài nhanh" là ô dán link → một dòng chỉ cách mở
/// bài. Không có con số tồn đọng ở bất kỳ đâu (YC-8.7).
class TodayTab extends StatefulWidget {
  const TodayTab({super.key});

  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends BasePageState<TodayTab, TodayBloc> {
  final _launcher = ArticleLauncher();

  @override
  void initState() {
    super.initState();
    bloc.add(const TodayPageInitiated());
  }

  @override
  Widget buildPage(BuildContext context) {
    return BlocBuilder<TodayBloc, TodayState>(
      builder: (context, state) {
        final summary = state.summary;
        if (summary == null) {
          return const SizedBox.shrink();
        }

        return _buildContent(context, state, summary);
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    TodayState state,
    HomeSummary summary,
  ) {
    final colors = context.colors;
    final isField = state.settings.quickOpen == QuickOpenMode.field;
    final now = DateTime.now();
    final date = GaplaiFormat.dateLong(now);
    final continueArticle = summary.continueArticle;
    // Ô dán link đứng đầu khi không có thẻ Đọc tiếp và không có từ đến lượt
    // (YC-8.1).
    final fieldOnTop =
        isField && continueArticle == null && !summary.hasReview;

    return SingleChildScrollView(
      child: AppGutter(
        vertical: AppSpace.s4,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppScreenTitle(
              title: S.current.homeTitle,
              // "Chào bạn quay lại" chỉ khi vắng từ 3 ngày, không nói vắng bao
              // lâu (YC-8.10).
              subtitle: summary.isReturningAfterAway
                  ? S.current.homeDateWelcomeBack(date)
                  : date,
              // Viên "Ngoại tuyến" chỉ để biết, không chặn gì.
              subtitleTrailing: state.isOnline
                  ? null
                  : OfflineChip(label: S.current.commonOffline),
              action: AppIconButton(
                icon: AppIcons.gear,
                color: colors.ink2,
                onTap: () => navigator.push(const AppRouteInfo.settings()),
                semanticsLabel: S.current.a11ySettings,
              ),
            ),
            const SizedBox(height: AppSpace.s6),
            if (fieldOnTop) ...[
              const OpenLinkForm(),
              const SizedBox(height: AppSpace.s5),
            ],
            if (summary.isNewUser) ...[
              const _NewUserLead(),
              const SizedBox(height: AppSpace.s4),
            ],
            // Chỗ của thẻ Đọc tiếp: có bài thì là thẻ, không có thì là lời mời
            // mở bài, cùng khung và lề với thẻ (YC-8.9).
            if (continueArticle != null)
              _ContinueSection(
                article: continueArticle,
                isAway: summary.isReturningAfterAway,
                onOpen: () => _launcher.openArticle(
                  continueArticle,
                  via: OpenMethod.continueCard,
                ),
                onMore: () => _openContinueMenu(continueArticle),
              )
            else
              _OpenInvite(isField: isField),
            const SizedBox(height: AppSpace.s5),
            _ReviewSection(
              summary: summary,
              items: state.items,
              onStart: () =>
                  navigator.push(const AppRouteInfo.review(source: 'home')),
            ),
            if (isField && !fieldOnTop) ...[
              const SizedBox(height: AppSpace.s5),
              const OpenLinkForm(),
            ],
            // Một dòng chỉ cách mở bài của chính mình, khi không có từ đến
            // lượt hoặc người mới (YC-8.1). Lời mời đã có dòng này rồi.
            if (continueArticle != null &&
                (!summary.hasReview || summary.isNewUser)) ...[
              const SizedBox(height: AppSpace.s5),
              Text(
                summary.isNewUser
                    ? (isField
                        ? S.current.homeNewUserHintField
                        : S.current.homeNewUserHintFab)
                    : (isField
                        ? S.current.homeInviteBodyField
                        : S.current.homeInviteBodyFab),
                style: AppType.callout.copyWith(color: colors.ink2),
              ),
            ],
            // Chỗ trống để nút nổi không che nội dung cuối màn.
            SizedBox(height: isField ? AppSpace.s6 : AppSize.fab + AppSpace.s6),
          ],
        ),
      ),
    );
  }

  /// Nút ⋯ của thẻ mở tấm trượt ngắn; đầu tấm nhắc lại bài.
  void _openContinueMenu(Article article) {
    AppBottomSheet.show<void>(
      context: context,
      builder: (sheetContext) => AppBottomSheet(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SourceBadge(domain: article.domain, size: SourceBadge.row),
                const SizedBox(width: AppSpace.s2),
                Expanded(
                  child: Text(
                    article.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.bodyStrong
                        .copyWith(color: sheetContext.colors.ink),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s3),
            MenuRow(
              label: S.current.continueMenuDismiss,
              hint: S.current.continueMenuDismissHint,
              onTap: () {
                Navigator.of(sheetContext).pop();
                _dismissContinue(article);
              },
            ),
            MenuRow(
              label: S.current.continueMenuHistory,
              onTap: () {
                Navigator.of(sheetContext).pop();
                MainActions.instance.requestTab(MainActions.tabHistory);
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Bài rời thẻ ngay; trạng thái ở Lịch sử giữ nguyên; thanh Hoàn tác
  /// (YC-8.9, YC-8.5).
  void _dismissContinue(Article article) {
    bloc.add(ContinueHiddenChanged(articleId: article.id, hidden: true));
    AppFeedback.instance.showUndo(
      S.current.continueDismissedSnack,
      screenReader: context.screenReaderOn,
      onUndo: () => bloc.add(
        ContinueHiddenChanged(articleId: article.id, hidden: false),
      ),
      // Chỉ gửi khi thanh Hoàn tác hết giờ mà không bị bấm (events.json).
      onExpire: () => GetIt.instance.get<AnalyticsRepository>().track(
            AnalyticsEvent.continueDismissed(progress: article.progress),
          ),
    );
  }
}

/// Thẻ Đọc tiếp với câu tại vị trí đọc (YC-8.9).
class _ContinueSection extends StatelessWidget {
  const _ContinueSection({
    required this.article,
    required this.isAway,
    required this.onOpen,
    required this.onMore,
  });

  final Article article;
  final bool isAway;
  final VoidCallback onOpen;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final firstRead = !article.hasBeenRead;
    final quote = firstRead
        ? ArticleText.firstSentence(article)
        : ArticleText.sentenceAt(article.paragraphs, article.position);
    final minutes = GaplaiFormat.readingMinutes(article.paragraphs);

    return ContinueCard(
      overline: S.current.continueOverline,
      domain: article.domain,
      title: article.title,
      sourceLabel: article.paragraphs.isEmpty
          ? article.domain
          : S.current.articleMeta(article.domain, minutes),
      quote: quote,
      quoteLabel: firstRead
          ? S.current.continueFirstSentence
          : (isAway
              ? S.current.continueStoppedHereAway
              : S.current.continueStoppedHere),
      actionLabel:
          firstRead ? S.current.continueStart : S.current.commonContinue,
      onAction: onOpen,
      onMore: onMore,
      moreSemanticsLabel: S.current.continueMoreA11y,
      // Vạch tiến độ mảnh không kèm số (YC-10.2).
      progress: firstRead ? null : article.progress,
      isFirstRead: firstRead,
    );
  }
}

/// Người mới: một câu có dấu tô nói đúng vòng lặp "lưu hôm nay, gặp lại ngày
/// mai" — thân thiện mà không cần ảnh minh họa.
class _NewUserLead extends StatelessWidget {
  const _NewUserLead();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IllustrationSentence(
          text: SampleArticle.paragraphs[1],
          highlight: SampleArticle.coachWord,
        ),
        const SizedBox(height: AppSpace.s3),
        Text(
          S.current.homeNewUserLead,
          style: AppType.bodyS.copyWith(color: colors.ink2),
        ),
      ],
    );
  }
}

/// Lời mời mở bài, cùng khung và lề với thẻ Đọc tiếp: một dòng hướng dẫn theo
/// cài đặt "Mở bài nhanh" và lối mở bài mẫu (YC-8.9).
class _OpenInvite extends StatelessWidget {
  const _OpenInvite({required this.isField});

  final bool isField;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: EmptyState(
        title: S.current.homeInviteTitle,
        body: isField
            ? S.current.homeInviteBodyField
            : S.current.homeInviteBodyFab,
        action: AppButton.secondary(
          label: S.current.commonOpenSample,
          onPressed: () => ArticleLauncher()
              .openById(SampleArticle.id, via: OpenMethod.sample),
        ),
      ),
    );
  }
}

/// Khối Gặp lại, hoặc một dòng có dấu tích khi hôm nay không còn từ nào.
class _ReviewSection extends StatelessWidget {
  const _ReviewSection({
    required this.summary,
    required this.items,
    required this.onStart,
  });

  final HomeSummary summary;
  final List<SavedItem> items;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    if (summary.isNewUser) {
      // Chưa có từ nào để Gặp lại nên chưa có khối Gặp lại.
      return Text(
        S.current.homeNewUserCard,
        style: AppType.bodyS.copyWith(color: context.colors.ink2),
      );
    }

    final queue = summary.reviewQueue;
    if (queue.isEmpty) {
      return ReviewBlockDone(
        message: summary.reviewedToday
            ? S.current.reviewAllDone
            : S.current.reviewNone,
      );
    }

    final count = queue.length;
    final minutes = GaplaiFormat.reviewMinutes(count);
    // Tối đa 3 từ của lượt, bằng dấu tô và không kèm nghĩa (YC-8.1).
    final words = queue.take(3).map((i) => i.lemma).toList();
    // "từ K bài bạn đã đọc": đếm số bài; ô chữ cái theo tên miền của bài.
    final articleUrls = <String>{
      for (final item in queue)
        for (final s in item.sentences)
          if (s.articleUrl != null && s.articleUrl!.isNotEmpty) s.articleUrl!,
    };
    final domains = <String>{for (final url in articleUrls) _domainOf(url)}
      ..remove('');

    return ReviewBlock(
      title: S.current.reviewTitle(count),
      durationLabel: S.current.reviewDuration(minutes),
      words: words,
      moreLabel: count > 3 ? S.current.reviewMore(count - 3) : null,
      sourceDomains: domains.take(3).toList(),
      sourcesLabel: S.current.reviewSources(articleUrls.length),
      startLabel: S.current.reviewStart,
      onStart: onStart,
      semanticsLabel: S.current.homeTimeA11y(count, minutes),
    );
  }

  static String _domainOf(String url) {
    final parsed = const LinkParser().parse(url);

    return parsed is ValidLink ? parsed.domain : '';
  }
}
