import 'package:auto_route/auto_route.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:resources/resources.dart';

import '../../app.dart';
import '../popups/display_settings_sheet.dart';
import 'bloc/reader_display_bloc.dart';
import 'bloc/reader_display_event.dart';

/// Màn Hiển thị bài đọc (mở từ ST-01 · Cài đặt → "Hiển thị bài đọc").
///
/// Khuôn B (màn đẩy vào). Cùng điều khiển với tấm trượt RD-03
/// ([DisplayControls]) nhưng vì mở từ Cài đặt — không có bài thật phía sau —
/// nên thêm một đoạn bài mẫu để xem trước cỡ chữ, phông và nền ngay khi chỉnh
/// (YC-1.11).
///
/// Lệch nhẹ với thiết kế: Hệ thống thiết kế 0.3.1 chỉ đặc tả RD-03 như tấm
/// trượt trong màn đọc, và ở ST-01 hàng "Hiển thị bài đọc" chỉ hiện giá trị.
/// Màn này là phần mở rộng để chỉnh được hiển thị khi chưa mở bài nào; tấm
/// trượt RD-03 trong màn đọc giữ nguyên.
@RoutePage()
class ReaderDisplayPage extends StatefulWidget {
  const ReaderDisplayPage({super.key});

  @override
  State<ReaderDisplayPage> createState() => _ReaderDisplayPageState();
}

class _ReaderDisplayPageState
    extends BasePageState<ReaderDisplayPage, ReaderDisplayBloc> {
  final _settings = GetIt.instance.get<SettingsRepository>();

  @override
  void initState() {
    super.initState();
    bloc.add(const ReaderDisplayPageInitiated());
  }

  @override
  Widget buildPage(BuildContext context) {
    return PushScaffold(
      title: S.current.displayTitle,
      leading: AppIconButton(
        icon: AppIcons.back,
        onTap: () => navigator.pop(),
        semanticsLabel: S.current.a11yBack,
      ),
      child: StreamBuilder<AppSettings>(
        stream: _settings.watch(),
        initialData: _settings.current,
        builder: (context, snapshot) {
          final display = (snapshot.data ?? _settings.current).display;

          return SingleChildScrollView(
            child: AppGutter(
              vertical: AppSpace.s4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Preview(display: display),
                  const SizedBox(height: AppSpace.s6),
                  const DisplayControls(),
                  const SizedBox(height: AppSpace.s6),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Khung bài mẫu: nền, phông và cỡ chữ đổi ngay theo [display], để người dùng
/// thấy kết quả mà không cần mở một bài thật.
class _Preview extends StatelessWidget {
  const _Preview({required this.display});

  final ReaderDisplay display;

  /// Nền đọc theo RD-03; "Theo máy" theo chế độ sáng, tối của hệ thống.
  AppColors _readerColors(BuildContext context) {
    switch (display.background) {
      case ReaderBackground.system:
        return MediaQuery.platformBrightnessOf(context) == Brightness.dark
            ? AppColors.dark
            : AppColors.light;
      case ReaderBackground.light:
        return AppColors.light;
      case ReaderBackground.sepia:
        return AppColors.sepia;
      case ReaderBackground.dark:
        return AppColors.dark;
    }
  }

  @override
  Widget build(BuildContext context) {
    final readerColors = _readerColors(context);
    final titleStyle = AppType.readTitle.copyWith(color: readerColors.ink);
    // Phông sans dùng family của giao diện; serif giữ Literata của readBody.
    final baseBody = display.font == ReaderFont.sans
        ? AppType.readBody.copyWith(fontFamily: AppType.body.fontFamily)
        : AppType.readBody;
    final bodyStyle = baseBody.copyWith(
      color: readerColors.ink,
      fontSize: display.fontSize,
      height: ReaderParagraph.lineHeight,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(
        color: readerColors.bg,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: context.colors.rule,
          width: AppBorder.hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.current.displayPreviewTitle, style: titleStyle),
          const SizedBox(height: AppSpace.s3),
          Text(S.current.displayPreviewBody, style: bodyStyle),
        ],
      ),
    );
  }
}
