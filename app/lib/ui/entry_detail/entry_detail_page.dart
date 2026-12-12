import 'package:auto_route/auto_route.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:resources/resources.dart';

import '../../app.dart';
import '../popups/edit_sentence_sheet.dart';
import 'bloc/entry_detail_bloc.dart';
import 'bloc/entry_detail_event.dart';
import 'bloc/entry_detail_state.dart';

/// VB-02 · Chi tiết mục từ
///
/// Khuôn B (màn đẩy vào). High-fidelity 0.8, VB-02:
///
/// > "Xóa mục" bằng chữ đỏ sẫm, không chỉ biểu tượng (quyết định #58). Hai
/// > viên thông tin: lần gặp lại tới và số câu gốc; KHÔNG đếm số lần nhớ
/// > (#82). Khi mục đã đến hạn, viên ghi "Có trong lượt Gặp lại hôm nay",
/// > không bao giờ ghi "quá hạn N ngày". Mỗi câu gốc một khối, giữ nghĩa đã
/// > chọn của chính câu đó. Hàng nguồn có "Mở bài"; Sửa câu, Xóa câu ở cuối
/// > khối.
///
/// Xóa câu hoặc mục: thực hiện ngay, thanh Hoàn tác vài giây, không hộp
/// thoại (YC-8.5). Xóa mục thì về Sổ từ (bảng chuyển màn).
@RoutePage()
class EntryDetailPage extends StatefulWidget {
  const EntryDetailPage({required this.itemId, super.key});

  final String itemId;

  @override
  State<EntryDetailPage> createState() => _EntryDetailPageState();
}

class _EntryDetailPageState
    extends BasePageState<EntryDetailPage, EntryDetailBloc> {
  final _learning = GetIt.instance.get<LearningRepository>();
  final _articles = GetIt.instance.get<ArticleRepository>();
  final _launcher = ArticleLauncher();
  static const _scheduler = ReviewScheduler();

  @override
  void initState() {
    super.initState();
    bloc.add(EntryDetailPageInitiated(itemId: widget.itemId));
  }

  @override
  Widget buildPage(BuildContext context) {
    return BlocBuilder<EntryDetailBloc, EntryDetailState>(
      builder: (context, state) {
        final item = state.item;
        final colors = context.colors;
        if (item == null) {
          return Scaffold(backgroundColor: colors.bg);
        }

        return _buildItem(context, item);
      },
    );
  }

  Widget _buildItem(BuildContext context, SavedItem item) {
    final colors = context.colors;
    final pos = GaplaiFormat.partOfSpeech(item.partOfSpeech);
    final sentences = List.of(item.sentences)
      ..sort((a, b) => b.savedAt.compareTo(a.savedAt));

    return PushScaffold(
      leading: AppIconButton(
        icon: AppIcons.back,
        onTap: () => navigator.pop(),
        semanticsLabel: S.current.a11yBack,
      ),
      actions: [
        AppButton.delete(
          label: S.current.entryDelete,
          onPressed: () => _deleteItem(item),
        ),
      ],
      child: SingleChildScrollView(
        child: AppGutter(
          vertical: AppSpace.s4,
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
                  ValueListenableBuilder<String?>(
                    valueListenable: PronunciationService.instance.playing,
                    builder: (context, playing, _) => AudioButton(
                      state: playing == item.lemma
                          ? AudioButtonState.playing
                          : AudioButtonState.ready,
                      onTap: () => _play(item.lemma),
                      semanticsLabel: S.current.a11yPlay(item.lemma),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s4),
              // Hai viên thông tin: lần gặp lại tới (con số học tập duy nhất
              // của màn, #82) và số câu gốc.
              Wrap(
                spacing: AppSpace.s2,
                runSpacing: AppSpace.s2,
                children: [
                  AppInfoChip(label: _dueLabel(item), icon: AppIcons.today),
                  AppInfoChip(
                    label: S.current.entrySentenceCount(item.sentences.length),
                    icon: AppIcons.doc,
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s7),
              Text(
                S.current.entrySentencesHeader,
                style: AppType.label.copyWith(color: colors.ink),
              ),
              const SizedBox(height: AppSpace.s2),
              for (final sentence in sentences) ...[
                _SentenceBlock(
                  sentence: sentence,
                  onOpen: sentence.hasSource
                      ? () => _launcher.openSourceUrl(
                            sentence.articleId,
                            sentence.articleUrl!,
                            via: OpenMethod.vocabEntry,
                            // Nhảy thẳng tới câu gốc đã lưu (YC-5.3).
                            anchorSentence: sentence.sentence,
                          )
                      : null,
                  onEdit: sentence.sentence.isEmpty
                      ? null
                      : () => _openEditSheet(item, sentence),
                  onDelete: () => _deleteSentence(item, sentence),
                ),
                const SizedBox(height: AppSpace.s3),
              ],
              const SizedBox(height: AppSpace.s6),
            ],
          ),
        ),
      ),
    );
  }

  /// Lần gặp lại tới, nói bằng lời trung tính (YC-8.4); không bao giờ "quá
  /// hạn N ngày" (YC-8.7).
  String _dueLabel(SavedItem item) {
    final days = _scheduler.daysUntilDue(item.review, DateTime.now());
    if (days <= 0) {
      return S.current.entryDueToday;
    }

    return days == 1 ? S.current.entryTomorrow : S.current.entryInDays(days);
  }

  Future<void> _play(String word) async {
    final result = await PronunciationService.instance.toggle(word);
    if (result == SpeakResult.noVoice) {
      AppFeedback.instance.showToast(S.current.audioNoVoice);
    }
  }

  /// Xóa cả mục: về Sổ từ, thanh Hoàn tác (bảng chuyển màn VB-02).
  Future<void> _deleteItem(SavedItem item) async {
    final screenReader = context.screenReaderOn;
    await _learning.deleteItem(item.id);
    navigator.pop();
    AppFeedback.instance.showUndo(
      S.current.entryDeletedSnack(item.lemma),
      screenReader: screenReader,
      onUndo: () => _learning.restoreItem(item),
    );
  }

  Future<void> _deleteSentence(SavedItem item, SourceSentence sentence) async {
    await _learning.deleteSentence(item.id, sentence.id);
    if (!mounted) {
      return;
    }
    AppFeedback.instance.showUndo(
      S.current.sentenceDeletedSnack,
      screenReader: context.screenReaderOn,
      onUndo: () => _learning.restoreItem(item),
    );
  }

  /// VB-03 · đoạn văn quanh câu lấy từ bài lưu tạm; không còn thì chỉ có
  /// chính câu đó (chỉ thu hẹp được).
  void _openEditSheet(SavedItem item, SourceSentence sentence) {
    final article =
        sentence.articleId == null ? null : _articles.byId(sentence.articleId!);
    final paragraph = article?.paragraphs
            .where((p) => p.contains(sentence.sentence))
            .firstOrNull ??
        sentence.sentence;

    AppBottomSheet.show<void>(
      context: context,
      isLongContent: true,
      builder: (_) => EditSentenceSheet(
        context: paragraph,
        sentence: sentence.sentence,
        onSave: (value) =>
            _learning.updateSentence(item.id, sentence.id, value),
      ),
    );
  }
}

/// Mỗi câu gốc một khối, giữ nghĩa đã chọn của chính câu đó.
class _SentenceBlock extends StatelessWidget {
  const _SentenceBlock({
    required this.sentence,
    required this.onDelete,
    this.onOpen,
    this.onEdit,
  });

  final SourceSentence sentence;
  final VoidCallback? onOpen;
  final VoidCallback? onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final url = sentence.articleUrl;
    final domain = url == null ? null : _domainOf(url);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (sentence.sentence.isNotEmpty)
            IllustrationSentence(
              text: sentence.sentence,
              highlight: sentence.surface,
            ),
          if (sentence.sense.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s2),
            Text(
              S.current.entryChosenSense(sentence.sense),
              style: AppType.callout.copyWith(color: colors.ink2),
            ),
          ],
          const SizedBox(height: AppSpace.s3),
          Row(
            children: [
              if (domain != null && domain.isNotEmpty) ...[
                SourceBadge(domain: domain, size: SourceBadge.row),
                const SizedBox(width: AppSpace.s2),
              ],
              Expanded(
                child: Text(
                  // Lưu từ ứng dụng khác: ghi nguồn này và ẩn link (YC-4.8).
                  sentence.hasSource
                      ? (sentence.articleTitle ?? domain ?? '')
                      : S.current.lk2Source,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.caption.copyWith(color: colors.ink2),
                ),
              ),
              if (onOpen != null)
                AppButton.text(
                  label: S.current.entryOpenArticle,
                  onPressed: onOpen,
                ),
            ],
          ),
          Divider(
            height: AppSpace.s4,
            thickness: AppBorder.hairline,
            color: colors.rule,
          ),
          Row(
            children: [
              if (onEdit != null) ...[
                AppButton.text(
                  label: S.current.entryEditSentence,
                  onPressed: onEdit,
                ),
                const SizedBox(width: AppSpace.s2),
              ],
              AppButton.delete(
                label: S.current.entryDeleteSentence,
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _domainOf(String url) {
  final parsed = const LinkParser().parse(url);

  return parsed is ValidLink ? parsed.domain : '';
}
