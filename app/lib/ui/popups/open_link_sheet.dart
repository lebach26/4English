import 'dart:io' show Platform;

import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:resources/resources.dart';

import '../../app.dart';

/// LN-01 · Mở bài (tấm trượt từ nút +)
///
/// High-fidelity 0.8, LN-01:
///
/// > Ô dán link nhận tiêu điểm ngay khi tấm trượt mở; nút Dán ở cuối ô (iOS sẽ
/// > hỏi quyền dán). Gợi ý link vừa sao chép thành một hàng có nút Mở: một
/// > chạm, không phải dán (YC-1.4). Nhắc cách Chia sẻ vì đó vẫn là điểm vào
/// > chính. Lối mở bài mẫu cho người chưa có bài nào.
class OpenLinkSheet extends StatelessWidget {
  const OpenLinkSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppBottomSheet(
      title: S.current.openSheetTitle,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OpenLinkForm(
              autofocus: true,
              onOpened: () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(height: AppSpace.s4),
            Text(
              S.current.openSheetShareHint,
              style: AppType.callout.copyWith(color: colors.ink2),
            ),
            const SizedBox(height: AppSpace.s2),
            AppButton.text(
              label: S.current.commonOpenSample,
              onPressed: () {
                Navigator.of(context).maybePop();
                ArticleLauncher()
                    .openById(SampleArticle.id, via: OpenMethod.sample);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Ô dán link cùng hành vi — dùng ở tấm LN-01 và trên Hôm nay khi "Mở bài
/// nhanh" là ô dán link (YC-8.6).
///
/// Trạng thái lỗi: ô đổi viền đỏ sẫm, nút trong ô thành "Xóa", lời báo ngay
/// dưới ô — không hộp thoại, không đổi màn. Gợi ý link vừa sao chép ẩn đi khi
/// đang có lỗi.
class OpenLinkForm extends StatefulWidget {
  const OpenLinkForm({
    this.autofocus = false,
    this.onOpened,
    super.key,
  });

  final bool autofocus;

  /// Mở bài thành công — tấm trượt dùng để tự đóng.
  final VoidCallback? onOpened;

  @override
  State<OpenLinkForm> createState() => _OpenLinkFormState();
}

class _OpenLinkFormState extends State<OpenLinkForm> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _launcher = ArticleLauncher();
  final _articles = GetIt.instance.get<ArticleRepository>();

  String? _error;
  ValidLink? _clipboardLink;
  bool _isOpening = false;

  LinkInputState get _state {
    if (_error != null) {
      return LinkInputState.error;
    }

    return _controller.text.trim().isEmpty
        ? LinkInputState.empty
        : LinkInputState.filled;
  }

  @override
  void initState() {
    super.initState();
    if (widget.autofocus) {
      // Ô dán link nhận tiêu điểm ngay khi tấm trượt mở.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _focusNode.requestFocus();
        }
      });
    }
    _readClipboardSuggestion();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// Gợi ý link vừa sao chép (YC-1.4, CÓ THỂ) — chỉ trên Android. Trên iOS
  /// việc đọc bộ nhớ tạm luôn bật hộp thoại hỏi quyền của hệ điều hành, nên
  /// chỉ đọc khi người dùng bấm Dán.
  Future<void> _readClipboardSuggestion() async {
    if (kIsWeb || !Platform.isAndroid) {
      return;
    }
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final parsed = const LinkParser().parse(data?.text ?? '');
      if (parsed is ValidLink && _articles.byId(parsed.id) == null && mounted) {
        setState(() => _clipboardLink = parsed);
      }
    } catch (_) {
      // Không đọc được bộ nhớ tạm: không gợi ý gì.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinkInput(
          placeholder: S.current.linkPlaceholder,
          semanticsLabel: S.current.linkFieldA11y,
          controller: _controller,
          focusNode: _focusNode,
          state: _state,
          errorMessage: _error,
          actionLabel: _actionLabel,
          onAction: _onAction,
          onSubmitted: (_) => _open(_controller.text),
          onChanged: (_) => setState(() => _error = null),
        ),
        if (_clipboardLink != null && _error == null) ...[
          const SizedBox(height: AppSpace.s2),
          ClipboardSuggestion(
            label: S.current.clipboardLabel,
            domain: _clipboardLink!.domain,
            openLabel: S.current.linkOpen,
            onOpen: () => _open(_clipboardLink!.url),
          ),
        ],
      ],
    );
  }

  String get _actionLabel {
    switch (_state) {
      case LinkInputState.empty:
        return S.current.linkPaste;
      case LinkInputState.filled:
        return S.current.linkOpen;
      case LinkInputState.error:
        return S.current.linkClear;
    }
  }

  Future<void> _onAction() async {
    switch (_state) {
      case LinkInputState.error:
        _controller.clear();
        setState(() => _error = null);
        _focusNode.requestFocus();
      case LinkInputState.empty:
        final data = await Clipboard.getData(Clipboard.kTextPlain);
        final text = data?.text?.trim() ?? '';
        if (text.isNotEmpty && mounted) {
          _controller.text = text;
          _controller.selection =
              TextSelection.collapsed(offset: _controller.text.length);
          setState(() => _error = null);
        }
      case LinkInputState.filled:
        await _open(_controller.text);
    }
  }

  Future<void> _open(String input) async {
    if (_isOpening) {
      return;
    }
    _isOpening = true;
    try {
      final result = await _launcher.openLink(
        input,
        beforeNavigate: widget.onOpened,
      );
      if (!mounted) {
        return;
      }
      switch (result) {
        case Launched():
          _controller.clear();
          setState(() => _error = null);
        case LaunchInvalid():
          setState(() => _error = S.current.linkErrorInvalid);
        case LaunchUnsupported(:final kind):
          setState(() => _error = S.current.linkErrorUnsupported(kind));
        case LaunchOffline():
          setState(() => _error = S.current.linkErrorOffline);
      }
    } finally {
      _isOpening = false;
    }
  }
}
