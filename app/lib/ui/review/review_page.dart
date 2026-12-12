import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:resources/resources.dart';

import '../../app.dart';
import '../popups/menu_sheets.dart';
import 'bloc/review_bloc.dart';
import 'bloc/review_event.dart';
import 'bloc/review_state.dart';

/// RV-01 · Gặp lại
///
/// Khuôn D. High-fidelity 0.8, RV-01:
///
/// > Tự nhớ trước khi nhìn; chấm thật; không thấy như bài tập.
///
/// - "Còn N từ": tính cả thẻ quay lại do "Chưa nhớ" (YC-5.14).
/// - "Chưa nhớ" đưa từ quay lại trong lượt; "Nhớ" giãn lịch theo thang
///   1, 3, 7, 14, 30 ngày (YC-5.7).
/// - Thoát ngay bằng ✕, không hỏi, giữ kết quả đã chấm (YC-5.15).
/// - Đổi kiểu thẻ ở menu ⋯ của lượt, không ở từng thẻ (YC-5.5).
@RoutePage()
class ReviewPage extends StatefulWidget {
  const ReviewPage({this.source = 'home', super.key});

  /// Nơi bắt đầu lượt: `home`, `finish_block`, `next_round` (YC-9).
  final String source;

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends BasePageState<ReviewPage, ReviewBloc> {
  final _flow = ReviewFlow.instance;

  @override
  void initState() {
    super.initState();
    _flow.isShowingDone = false;
    bloc.add(ReviewPageInitiated(source: widget.source));
  }

  @override
  Widget buildPage(BuildContext context) {
    return BlocBuilder<ReviewBloc, ReviewState>(
      builder: (context, state) {
        final session = _flow.session;
        final card = session?.current;
        final item = session?.currentItem;
        if (!state.isLoaded || session == null) {
          return Scaffold(backgroundColor: context.colors.bg);
        }
        if (card == null || item == null) {
          return _EmptyReview(onExit: _exit);
        }

        return _buildSession(context, session, card, item);
      },
    );
  }

  Widget _buildSession(
    BuildContext context,
    ReviewSession session,
    SessionCard card,
    SavedItem item,
  ) {
    final colors = context.colors;
    final flipped = _flow.isFlipped;
    final byWord = _flow.cardType == CardType.byWord;
    final sentence = _pickSentence(item);
    // Mục không có câu gốc lẫn ví dụ: luôn dùng thẻ theo từ (Hệ thống thiết
    // kế, ReviewCard — "Không có câu gốc").
    final useWordCard =
        byWord || (sentence == null && item.dictionaryExample.isEmpty);

    return ValueListenableBuilder<UndoRequest?>(
      valueListenable: AppFeedback.instance.undo,
      builder: (context, undo, _) => ReviewScaffold(
        topBar: AppTopBar(
          leading: AppIconButton(
            icon: AppIcons.x,
            onTap: _exit,
            semanticsLabel: S.current.rvExitA11y,
          ),
          // Bộ đếm được đọc to khi đổi (live region lịch sự).
          titleWidget: Semantics(
            liveRegion: true,
            child: Center(
              child: Text(
                S.current.rvRemaining(session.remaining),
                style: AppType.titleS.copyWith(color: colors.ink),
              ),
            ),
          ),
          actions: [
            AppIconButton(
              icon: AppIcons.more,
              onTap: _openCardTypeMenu,
              semanticsLabel: S.current.rvMoreA11y,
            ),
          ],
        ),
        progress: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSize.gutter),
          child: ReadingProgress(
            progress: session.total == 0 ? 0 : session.done / session.total,
          ),
        ),
        undoBar: undo == null ? null : const UndoHost(),
        gradeBar: flipped
            ? GradeBar(
                forgotLabel: S.current.rvForgot,
                forgotHint: S.current.rvForgotHint,
                rememberedLabel: S.current.rvRemembered,
                rememberedHint:
                    S.current.rvRememberedHint(session.currentRememberInterval),
                onForgot: () =>
                    bloc.add(const ReviewCardGraded(remembered: false)),
                onRemembered: () =>
                    bloc.add(const ReviewCardGraded(remembered: true)),
              )
            : AppButton.primary(
                label: S.current.rvFlip,
                onPressed: () => bloc.add(const ReviewCardFlipped()),
                isExpanded: true,
              ),
        child: _CardAdvance(
          version: _flow.cardVersion,
          child: ReviewCardStack(
            remaining: session.remaining,
            child: GestureDetector(
              // Chạm thẻ cũng lật được (bảng Chuyển động — "Lật thẻ").
              onTap: flipped ? null : () => bloc.add(const ReviewCardFlipped()),
              child: FlipCard(
                showBack: flipped,
                front: useWordCard
                    ? _FrontByWord(item: item, isAgain: card.isAgain)
                    : _FrontBySentence(
                        item: item,
                        sentence: sentence,
                        isAgain: card.isAgain,
                      ),
                back: _Back(item: item, sentence: sentence),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Câu gốc dùng cho lần ôn này: lần lượt dùng các câu khác nhau qua các
  /// lần ôn (YC-5.6).
  SourceSentence? _pickSentence(SavedItem item) {
    final sentences =
        item.sentences.where((s) => s.sentence.trim().isNotEmpty).toList();
    if (sentences.isEmpty) {
      return null;
    }
    final turn = item.review.rememberedCount + item.review.forgotCount;

    return sentences[turn % sentences.length];
  }

  void _exit() {
    final answered = _flow.answeredCount;
    AppFeedback.instance.dismissUndo();
    navigator.pop();
    if (answered > 0) {
      AppFeedback.instance.showToast(S.current.rvExitToast(answered));
    }
  }

  void _openCardTypeMenu() {
    AppBottomSheet.show<void>(
      context: context,
      builder: (_) => CardTypeMenuSheet(
        isBySentence: _flow.cardType == CardType.bySentence,
        onChanged: (bySentence) => _flow.setCardType(
          bySentence ? CardType.bySentence : CardType.byWord,
        ),
      ),
    );
  }
}

/// Thẻ mới trượt vào 16 px và mờ, 200 ms decelerate (bảng Chuyển động —
/// "Chuyển thẻ"). Giảm chuyển động: chỉ mờ.
class _CardAdvance extends StatelessWidget {
  const _CardAdvance({required this.version, required this.child});

  final int version;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduce = context.reduceMotion;

    return AnimatedSwitcher(
      duration: reduce ? AppMotion.reduced : AppMotion.cardAdvance,
      switchInCurve: AppMotion.decelerate,
      // Thẻ cũ biến ngay: chấm nhanh liên tục thì hiệu ứng trước bị cắt.
      reverseDuration: Duration.zero,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: reduce
            ? child
            : AnimatedBuilder(
                animation: animation,
                child: child,
                builder: (context, child) => Transform.translate(
                  offset: Offset(AppSpace.s4 * (1 - animation.value), 0),
                  child: child,
                ),
              ),
      ),
      child: KeyedSubtree(key: ValueKey(version), child: child),
    );
  }
}

/// Dòng nguồn ở mặt trước: tên bài và lúc lưu; thẻ quay lại thêm "Gặp lại
/// trong lượt ·"; mục lưu từ ứng dụng khác ghi "Tra từ ứng dụng khác".
String _frontSource(SavedItem item, SourceSentence? sentence, bool isAgain) {
  final now = DateTime.now();
  final saved = sentence?.savedAt ?? item.createdAt;
  final title = sentence?.articleTitle;
  final base = title == null || title.isEmpty
      ? S.current.lk2Source
      : S.current.rvFrontSource(title, GaplaiFormat.ago(saved, now));

  return isAgain ? '${S.current.rvAgainPrefix}${S.current.metaSep}$base' : base;
}

/// Mặt trước, thẻ theo câu: ô chữ cái nguồn 20, tên bài và lúc lưu; câu gốc
/// `readCard` chỉ tô cụm cần nhớ, KHÔNG lộ nghĩa; dòng nhắc.
class _FrontBySentence extends StatelessWidget {
  const _FrontBySentence({
    required this.item,
    required this.sentence,
    required this.isAgain,
  });

  final SavedItem item;
  final SourceSentence? sentence;
  final bool isAgain;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final source = sentence;
    final domain =
        source?.articleUrl == null ? null : _domainOf(source!.articleUrl!);

    return ReviewCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (domain != null) ...[
                SourceBadge(domain: domain, size: SourceBadge.reviewCard),
                const SizedBox(width: AppSpace.s2),
              ],
              Expanded(
                child: Text(
                  _frontSource(item, source, isAgain),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.caption.copyWith(color: colors.ink2),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s5),
          if (source == null) ...[
            // Không có câu gốc: dùng ví dụ từ điển (YC-4.8).
            AppOverline(label: S.current.rvDictExample),
            const SizedBox(height: AppSpace.s2),
            IllustrationSentence(
              text: item.dictionaryExample,
              highlight: item.lemma,
              textStyle: AppType.readCard,
            ),
          ] else
            IllustrationSentence(
              text: source.sentence,
              highlight: source.surface,
              textStyle: AppType.readCard,
            ),
          const SizedBox(height: AppSpace.s5),
          // Lời nhắc dựa trên nghiên cứu: cố nhớ rồi sai vẫn giúp học tốt hơn.
          Text(
            S.current.rvFrontHint,
            style: AppType.callout.copyWith(color: colors.ink2),
          ),
        ],
      ),
    );
  }
}

/// Mặt trước, thẻ theo từ: chỉ có từ và nút phát âm, căn giữa (YC-5.4).
/// Âm thanh KHÔNG tự phát.
class _FrontByWord extends StatelessWidget {
  const _FrontByWord({required this.item, required this.isAgain});

  final SavedItem item;
  final bool isAgain;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final latest = item.latestSentence;

    return ReviewCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            _frontSource(item, latest, isAgain),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.caption.copyWith(color: colors.ink2),
          ),
          const SizedBox(height: AppSpace.s7),
          Text(item.lemma, style: AppType.wordL.copyWith(color: colors.ink)),
          const SizedBox(height: AppSpace.s3),
          _AudioFor(word: item.lemma),
          const SizedBox(height: AppSpace.s7),
          Text(
            S.current.rvFrontHint,
            textAlign: TextAlign.center,
            style: AppType.callout.copyWith(color: colors.ink2),
          ),
        ],
      ),
    );
  }
}

/// Mặt sau: từ `wordL`, IPA · từ loại, nút phát âm; nghĩa đã chọn `title`; câu
/// gốc `readSmall`; dòng dạng từ; nút chữ Dịch câu; dòng nguồn có link về bài
/// (YC-5.3).
class _Back extends StatefulWidget {
  const _Back({required this.item, required this.sentence});

  final SavedItem item;
  final SourceSentence? sentence;

  @override
  State<_Back> createState() => _BackState();
}

class _BackState extends State<_Back> {
  final _translation = GetIt.instance.get<TranslationRepository>();
  bool _translating = false;
  String? _translated;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final item = widget.item;
    final sentence = widget.sentence;
    final sense = sentence?.sense ?? '';
    final pos = GaplaiFormat.partOfSpeech(item.partOfSpeech);
    final formLine = sentence == null ? null : _formLine(item, sentence);
    final sentenceText = sentence?.sentence ?? item.dictionaryExample;

    return ReviewCard(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.lemma,
                        style: AppType.wordL.copyWith(color: colors.ink),
                      ),
                      if (item.ipa.isNotEmpty || pos.isNotEmpty)
                        Text(
                          item.ipa.isEmpty
                              ? pos
                              : S.current.entryIpaPos(item.ipa, pos),
                          style: AppType.ipa.copyWith(color: colors.ink2),
                        ),
                    ],
                  ),
                ),
                _AudioFor(word: item.lemma),
              ],
            ),
            if (formLine != null) ...[
              const SizedBox(height: AppSpace.s1),
              Text(formLine,
                  style: AppType.caption.copyWith(color: colors.ink2)),
            ],
            if (sense.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s4),
              Text(sense, style: AppType.title.copyWith(color: colors.ink)),
            ],
            if (sentenceText.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s4),
              Text(
                sentenceText,
                style: AppType.readSmall.copyWith(color: colors.ink2),
              ),
              const SizedBox(height: AppSpace.s2),
              AppButton.text(
                label: S.current.commonTranslate,
                isLoading: _translating,
                onPressed: _translating ? null : () => _translate(sentenceText),
              ),
              if (_translated != null || _error != null)
                TranslationBox(
                  // Tạm ẩn dòng "Dịch trên máy bằng ML Kit" theo yêu cầu. Bật
                  // lại bằng: creditLabel: S.current.lookupMlKitCredit (YC-3.7).
                  translation: _translated,
                  errorMessage: _error,
                  retryLabel: S.current.commonRetry,
                  onRetry: () => _translate(sentenceText),
                ),
            ],
            const SizedBox(height: AppSpace.s2),
            _SourceLink(sentence: sentence),
          ],
        ),
      ),
    );
  }

  String? _formLine(SavedItem item, SourceSentence sentence) {
    if (sentence.surface.toLowerCase() == item.lemma.toLowerCase()) {
      return null;
    }
    final candidate = const Lemmatizer()
        .candidates(sentence.surface)
        .where((c) => c.lemma == item.lemma.toLowerCase())
        .firstOrNull;
    if (candidate == null) {
      return null;
    }

    return GaplaiFormat.formLine(LookupResult(
      surface: sentence.surface,
      form: candidate.form,
      entry: DictionaryEntry(
        lemma: item.lemma,
        senses: const [],
        partOfSpeech: item.partOfSpeech,
      ),
    ));
  }

  Future<void> _translate(String text) async {
    setState(() {
      _translating = true;
      _error = null;
    });
    final result = await _translation.translate(text);
    unawaited(GetIt.instance.get<AnalyticsRepository>().track(
          AnalyticsEvent.sentenceTranslated(failure: result.failure),
        ));
    if (!mounted) {
      return;
    }
    setState(() {
      _translating = false;
      _translated = result.text;
      _error = result.isSuccess
          ? null
          : (result.failure == TranslationFailure.offlineNoModel
              ? S.current.lookupTranslateOffline
              : S.current.lookupTranslateError);
    });
  }
}

/// Dòng nguồn ở mặt sau: chạm để mở bài (YC-5.3). Mục lưu từ ứng dụng khác
/// ghi "Tra từ ứng dụng khác" và không có link (YC-4.8).
class _SourceLink extends StatelessWidget {
  const _SourceLink({required this.sentence});

  final SourceSentence? sentence;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final s = sentence;
    if (s == null || !s.hasSource) {
      return Text(
        S.current.lk2Source,
        style: AppType.caption.copyWith(color: colors.ink2),
      );
    }
    final label = S.current.rvBackSource(
      _domainOf(s.articleUrl!),
      s.articleTitle ?? '',
    );

    return AppTapTarget(
      onTap: () => ArticleLauncher().openSourceUrl(s.articleId, s.articleUrl!),
      semanticsLabel: label,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppType.caption.copyWith(
            color: colors.accent,
            decoration: TextDecoration.underline,
            decorationColor: colors.accent,
          ),
        ),
      ),
    );
  }
}

class _AudioFor extends StatelessWidget {
  const _AudioFor({required this.word});

  final String word;

  @override
  Widget build(BuildContext context) {
    final audio = PronunciationService.instance;

    return ValueListenableBuilder<String?>(
      valueListenable: audio.playing,
      builder: (context, playing, _) => AudioButton(
        state:
            playing == word ? AudioButtonState.playing : AudioButtonState.ready,
        semanticsLabel: S.current.a11yPlay(word),
        onTap: () async {
          final result = await audio.toggle(word);
          if (result == SpeakResult.noVoice) {
            AppFeedback.instance.showToast(S.current.audioNoVoice);
          }
        },
      ),
    );
  }
}

/// Không có từ nào đến lượt (YC-5.10): báo rõ và gợi ý mở bài để đọc.
class _EmptyReview extends StatelessWidget {
  const _EmptyReview({required this.onExit});

  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    return PushScaffold(
      leading: AppIconButton(
        icon: AppIcons.x,
        onTap: onExit,
        semanticsLabel: S.current.rvExitA11y,
      ),
      child: AppGutter(
        vertical: AppSpace.s6,
        child: EmptyState(
          title: S.current.reviewNone,
          body: S.current.homeInviteBodyFab,
          action: AppButton.secondary(
            label: S.current.finOpenNew,
            onPressed: () {
              onExit();
              MainActions.instance.requestOpenLinkSheet();
            },
          ),
        ),
      ),
    );
  }
}

String _domainOf(String url) {
  final parsed = const LinkParser().parse(url);

  return parsed is ValidLink ? parsed.domain : '';
}
