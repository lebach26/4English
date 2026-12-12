import 'package:flutter/material.dart';
import 'package:resources/resources.dart';

import '../../app.dart';

/// VB-03 · Sửa câu gốc (tấm trượt từ "Sửa câu")
///
/// High-fidelity 0.8, VB-03:
///
/// > Tấm trượt mở từ "Sửa câu" ở chi tiết mục từ; mục từ vẫn thấy phía sau.
/// > Đoạn văn quanh câu, phần đang chọn nền hồng nhạt với hai tay nắm màu
/// > nhấn. Một dòng phản hồi về độ dài câu, giúp thẻ ôn không quá dài. Lưu
/// > hoặc Hủy; đóng mà không lưu thì giữ câu cũ.
///
/// Chỉnh phạm vi câu theo từng từ (YC-4.3): kéo hai đầu, hoặc chạm một từ để
/// dời đầu gần nhất tới đó. Trình đọc màn hình: mỗi tay nắm có thao tác tăng,
/// giảm một từ.
class EditSentenceSheet extends StatefulWidget {
  const EditSentenceSheet({
    required this.context,
    required this.sentence,
    required this.onSave,
    super.key,
  });

  /// Đoạn văn chứa câu (bài lưu tạm); không có thì chính câu đó.
  final String context;
  final String sentence;
  final ValueChanged<String> onSave;

  @override
  State<EditSentenceSheet> createState() => _EditSentenceSheetState();
}

class _EditSentenceSheetState extends State<EditSentenceSheet> {
  /// Câu quá dài sẽ khó nhớ; nhắc khi vượt (bảng Ca biên: dưới 30 từ).
  static const int _maxWords = 30;

  late final List<String> _tokens =
      widget.context.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
  late final List<GlobalKey> _keys =
      List.generate(_tokens.length, (_) => GlobalKey());
  late int _start;
  late int _end;

  /// Tay nắm đang kéo: `true` = đầu câu.
  bool? _draggingStart;

  @override
  void initState() {
    super.initState();
    _locateSentence();
  }

  /// Đặt phạm vi ban đầu đúng câu đang lưu trong đoạn.
  void _locateSentence() {
    final words =
        widget.sentence.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    for (var i = 0; i + words.length <= _tokens.length; i++) {
      var match = true;
      for (var k = 0; k < words.length; k++) {
        if (_tokens[i + k] != words[k]) {
          match = false;
          break;
        }
      }
      if (match) {
        _start = i;
        _end = i + words.length - 1;

        return;
      }
    }
    _start = 0;
    _end = _tokens.isEmpty ? 0 : _tokens.length - 1;
  }

  String get _selection => _tokens.sublist(_start, _end + 1).join(' ');

  int? _tokenAt(Offset global) {
    for (var i = 0; i < _keys.length; i++) {
      final box = _keys[i].currentContext?.findRenderObject();
      if (box is RenderBox && box.attached) {
        final local = box.globalToLocal(global);
        if (box.paintBounds.inflate(AppSpace.s1).contains(local)) {
          return i;
        }
      }
    }

    return null;
  }

  void _moveBoundary(int index, {bool? start}) {
    setState(() {
      final moveStart =
          start ?? (index - _start).abs() <= (index - _end).abs();
      if (moveStart) {
        _start = index.clamp(0, _end);
      } else {
        _end = index.clamp(_start, _tokens.length - 1);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final count = _end - _start + 1;

    return AppBottomSheet(
      title: S.current.editTitle,
      bottomBar: AppButtonBar(
        secondary: AppButton.neutral(
          label: S.current.commonCancel,
          onPressed: () => Navigator.of(context).pop(),
          isExpanded: true,
        ),
        primary: AppButton.primary(
          label: S.current.commonSave,
          onPressed: _tokens.isEmpty
              ? null
              : () {
                  widget.onSave(_selection);
                  Navigator.of(context).pop();
                },
          isExpanded: true,
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              S.current.editHint,
              style: AppType.callout.copyWith(color: colors.ink2),
            ),
            const SizedBox(height: AppSpace.s4),
            GestureDetector(
              onPanStart: (d) {
                final index = _tokenAt(d.globalPosition);
                if (index != null) {
                  _draggingStart =
                      (index - _start).abs() <= (index - _end).abs();
                }
              },
              onPanUpdate: (d) {
                final index = _tokenAt(d.globalPosition);
                if (index != null && _draggingStart != null) {
                  _moveBoundary(index, start: _draggingStart);
                }
              },
              onPanEnd: (_) => _draggingStart = null,
              child: Wrap(
                runSpacing: AppSpace.s1,
                children: [
                  for (var i = 0; i < _tokens.length; i++)
                    _token(context, i),
                ],
              ),
            ),
            if (count > _maxWords) ...[
              const SizedBox(height: AppSpace.s3),
              Text(
                S.current.editTooLong(count),
                style: AppType.caption.copyWith(color: colors.ink2),
              ),
            ],
            const SizedBox(height: AppSpace.s2),
          ],
        ),
      ),
    );
  }

  Widget _token(BuildContext context, int i) {
    final colors = context.colors;
    final selected = i >= _start && i <= _end;
    final style = AppType.readSmall.copyWith(
      color: selected ? colors.ink : colors.ink2,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (i == _start)
          _Handle(
            semanticsLabel: S.current.editStartA11y,
            onIncrease: _start < _end ? () => _moveBoundary(_start + 1, start: true) : null,
            onDecrease: _start > 0 ? () => _moveBoundary(_start - 1, start: true) : null,
          ),
        GestureDetector(
          key: _keys[i],
          onTap: () => _moveBoundary(i),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s0),
            color: selected ? colors.accentSoft : null,
            child: Text(i == _end ? _tokens[i] : '${_tokens[i]} ', style: style),
          ),
        ),
        if (i == _end)
          _Handle(
            semanticsLabel: S.current.editEndA11y,
            onIncrease: _end < _tokens.length - 1
                ? () => _moveBoundary(_end + 1, start: false)
                : null,
            onDecrease: _end > _start ? () => _moveBoundary(_end - 1, start: false) : null,
          ),
      ],
    );
  }
}

/// Tay nắm màu nhấn ở hai đầu phần đang chọn.
class _Handle extends StatelessWidget {
  const _Handle({
    required this.semanticsLabel,
    this.onIncrease,
    this.onDecrease,
  });

  final String semanticsLabel;
  final VoidCallback? onIncrease;
  final VoidCallback? onDecrease;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      label: semanticsLabel,
      onIncrease: onIncrease,
      onDecrease: onDecrease,
      child: Container(
        width: AppSpace.s1,
        height: AppSpace.s6,
        margin: const EdgeInsets.symmetric(horizontal: AppSpace.s0),
        decoration: BoxDecoration(
          color: colors.accent,
          borderRadius: BorderRadius.circular(AppRadius.mark),
        ),
      ),
    );
  }
}
