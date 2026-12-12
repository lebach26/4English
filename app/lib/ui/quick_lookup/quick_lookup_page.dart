import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:resources/resources.dart';

import '../../app.dart';
import '../popups/lookup_sheet_view.dart';
import 'bloc/quick_lookup_bloc.dart';
import 'bloc/quick_lookup_event.dart';

/// LK-02 · Tra nhanh từ ứng dụng khác (Android)
///
/// High-fidelity 0.8, LK-02:
///
/// > Ứng dụng đọc truyện của người dùng vẫn ở phía sau; người dùng chọn chữ và
/// > chọn "Tra bằng Gaplai". Hộp tra nổi, bo 26, cách mép 10: rõ ràng là một
/// > lớp phủ trên ứng dụng khác. Đoạn chọn có nhiều từ: chọn từ cần tra bằng
/// > các viên chữ (YC-1.12). Nội dung tra giống hệt bảng tra trong ứng dụng.
/// > Ghi rõ đoạn được lưu làm câu gốc; lưu xong đóng hộp, trở về ứng dụng cũ.
///
/// Điểm vào là mục "Tra bằng Gaplai" của menu chọn chữ Android
/// (`PROCESS_TEXT`) — phần gốc của hệ điều hành chưa được nối; màn này nhận
/// đoạn chữ qua [selection].
@RoutePage()
class QuickLookupPage extends StatefulWidget {
  const QuickLookupPage({this.selection = '', super.key});

  /// Đoạn chữ người dùng chọn ở ứng dụng khác.
  final String selection;

  @override
  State<QuickLookupPage> createState() => _QuickLookupPageState();
}

class _QuickLookupPageState
    extends BasePageState<QuickLookupPage, QuickLookupBloc> {
  /// Bo 26 và cách mép 10 là hai con số riêng của hộp nổi này, ghi rõ trong
  /// khung high-fidelity nên giữ đúng.
  static const double _boxRadius = 26;
  static const double _boxInset = 10;

  late final List<String> _words = widget.selection
      .split(RegExp(r'\s+'))
      .map((w) => w.replaceAll(RegExp(r'''^[^A-Za-z]+|[^A-Za-z]+$'''), ''))
      .where((w) => w.isNotEmpty)
      .toSet()
      .toList();
  late String? _selectedWord = _words.length == 1 ? _words.first : null;

  bool get _isMultiWord => _words.length > 1;

  @override
  void initState() {
    super.initState();
    bloc.add(const QuickLookupPageInitiated());
  }

  @override
  Widget buildPage(BuildContext context) {
    final colors = context.colors;
    final selected = _selectedWord;

    return Scaffold(
      // Ứng dụng khác vẫn ở phía sau: nền trong suốt, chỉ có lớp mờ.
      backgroundColor: colors.scrimStrong,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(_boxInset),
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.8,
              ),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(_boxRadius),
                boxShadow: context.elevation2,
              ),
              clipBehavior: Clip.antiAlias,
              child: selected == null
                  ? _buildPicker(colors)
                  : LookupPanel(
                      key: ValueKey(selected),
                      text: selected,
                      // YC-4.8: lưu một từ lẻ thì không có câu gốc; đoạn nhiều
                      // từ được lưu làm câu gốc. Nguồn ghi "Tra từ ứng dụng
                      // khác", không có link.
                      lookupContext: LookupContext(
                        sentence: _isMultiWord ? widget.selection.trim() : '',
                      ),
                      showSentence: _isMultiWord,
                      fromProcessText: true,
                      onClose: () => navigator.pop(),
                      onBackToWords: _isMultiWord
                          ? () => setState(() => _selectedWord = null)
                          : null,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPicker(AppColors colors) {
    return Padding(
      padding: const EdgeInsets.all(AppSpace.s5),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    S.current.lk2Source,
                    style: AppType.caption.copyWith(color: colors.ink2),
                  ),
                ),
                AppIconButton(
                  icon: AppIcons.x,
                  color: colors.ink2,
                  onTap: () => navigator.pop(),
                  semanticsLabel: S.current.a11yClose,
                ),
              ],
            ),
            Text(
              S.current.lk2ChooseWord,
              style: AppType.title.copyWith(color: colors.ink),
            ),
            const SizedBox(height: AppSpace.s3),
            Wrap(
              spacing: AppSpace.s2,
              runSpacing: AppSpace.s2,
              children: [
                for (final word in _words)
                  AppChoiceChip(
                    label: word,
                    onTap: () => setState(() => _selectedWord = word),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.s3),
            Text(
              S.current.lk2SentenceNote,
              style: AppType.caption.copyWith(color: colors.ink2),
            ),
          ],
        ),
      ),
    );
  }
}
