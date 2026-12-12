import 'package:auto_route/auto_route.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:resources/resources.dart';

import '../../app.dart';
import '../popups/wipe_data_dialog.dart';
import 'bloc/settings_bloc.dart';
import 'bloc/settings_event.dart';

/// ST-01 · Cài đặt
///
/// Khuôn B (màn đẩy vào), vào bằng nút bánh răng ở Hôm nay.
///
/// High-fidelity 0.8, ST-01:
///
/// > Tiêu đề lớn căn trái, cùng kiểu với các tab. Giá trị hiện tại bên phải
/// > mỗi hàng: biết cài đặt đang ở đâu mà không phải mở. Khối bo góc theo
/// > nhóm, biểu tượng nét mảnh màu phụ. Xuất sổ từ ghi số mục để người dùng
/// > biết có gì trong tệp. Xóa toàn bộ dữ liệu ở khối riêng, chữ đỏ sẫm, cách
/// > xa các mục khác.
@RoutePage()
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends BasePageState<SettingsPage, SettingsBloc> {
  final _settings = GetIt.instance.get<SettingsRepository>();
  final _learning = GetIt.instance.get<LearningRepository>();
  final _articles = GetIt.instance.get<ArticleRepository>();
  final _reset = GetIt.instance.get<DataResetRepository>();
  final _version = PackageInfo.fromPlatform();
  final _models = GetIt.instance.get<TranslationModelRepository>();

  @override
  void initState() {
    super.initState();
    bloc.add(const SettingsPageInitiated());
    // Trạng thái thật của bộ dịch câu trên máy.
    _models.refresh().catchError((Object _) => _models.state);
  }

  @override
  Widget buildPage(BuildContext context) {
    final colors = context.colors;

    return PushScaffold(
      leading: AppIconButton(
        icon: AppIcons.back,
        onTap: () => navigator.pop(),
        semanticsLabel: S.current.a11yBack,
      ),
      child: StreamBuilder<AppSettings>(
        stream: _settings.watch(),
        initialData: _settings.current,
        builder: (context, snapshot) {
          final settings = snapshot.data ?? _settings.current;

          return StreamBuilder<List<SavedItem>>(
            stream: _learning.watchItems(),
            initialData: _learning.items,
            builder: (context, itemsSnapshot) => _buildList(
              context,
              colors,
              settings,
              itemsSnapshot.data ?? const [],
            ),
          );
        },
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    AppColors colors,
    AppSettings settings,
    List<SavedItem> items,
  ) {
    final isFab = settings.quickOpen == QuickOpenMode.fab;

    return SingleChildScrollView(
      child: AppGutter(
        vertical: AppSpace.s4,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppScreenTitle(title: S.current.settingsTitle),
            const SizedBox(height: AppSpace.s6),
            SettingsGroup(
              header: S.current.settingsGroupRead,
              rows: [
                SettingsRow(
                  icon: AppIcons.aa,
                  label: S.current.settingsDisplay,
                  value: _displayValue(settings.display),
                  // Mở màn Hiển thị (có bài mẫu xem trước) thay vì tấm trượt
                  // RD-03 — ở Cài đặt không có bài thật phía sau để xem.
                  onTap: () =>
                      navigator.push(const AppRouteInfo.readerDisplay()),
                ),
                // Bộ dịch câu trên máy (ML Kit): hàng chỉ để biết, không chạm
                // được — tải ở bảng tra hoặc tự tải khi có Wi-Fi (YC-3.3).
                StreamBuilder<TranslationModelState>(
                  stream: _models.watch(),
                  initialData: _models.state,
                  builder: (context, snapshot) => SettingsRow(
                    icon: AppIcons.trans,
                    label: S.current.settingsModel,
                    value: switch (snapshot.data) {
                      // ML Kit không cho biết dung lượng thật; tài liệu ML
                      // Kit ghi khoảng 30 MB mỗi mô hình ngôn ngữ.
                      TranslationModelState.ready =>
                        S.current.settingsModelReady(30),
                      TranslationModelState.downloading =>
                        S.current.lookupModelLoading,
                      _ => S.current.settingsModelMissing,
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s5),
            SettingsGroup(
              header: S.current.settingsGroupUi,
              rows: [
                SettingsRow(
                  icon: AppIcons.plus,
                  label: S.current.settingsQuickOpen,
                  value: isFab
                      ? S.current.settingsQuickOpenFab
                      : S.current.settingsQuickOpenField,
                  onTap: () => navigator.push(const AppRouteInfo.quickOpen()),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s5),
            SettingsGroup(
              header: S.current.settingsGroupData,
              rows: [
                SettingsRow(
                  icon: AppIcons.lock,
                  label: S.current.settingsPrivacy,
                  value: settings.hasConsent
                      ? S.current.settingsPrivacyOn
                      : S.current.settingsPrivacyOff,
                  onTap: () => navigator.push(const AppRouteInfo.privacy()),
                ),
                SettingsRow(
                  icon: AppIcons.doc,
                  label: S.current.settingsExport,
                  value: S.current.settingsExportValue(items.length),
                  onTap: () => VocabExport().run(),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s5),
            SettingsGroup(
              header: S.current.settingsGroupInfo,
              rows: [
                SettingsRow(
                  icon: AppIcons.info,
                  label: S.current.settingsAbout,
                  onTap: () => navigator.push(const AppRouteInfo.about()),
                ),
                SettingsRow(
                  icon: AppIcons.ban,
                  label: S.current.settingsPolicy,
                  onTap: () => navigator.push(const AppRouteInfo.policy()),
                ),
              ],
            ),
            // Xóa toàn bộ dữ liệu ở khối RIÊNG, cách xa các mục khác.
            const SizedBox(height: AppSpace.s9),
            SettingsGroup(
              rows: [
                SettingsRow(
                  icon: AppIcons.trash,
                  label: S.current.settingsWipe,
                  isDanger: true,
                  onTap: () => _openWipeDialog(items.length),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s5),
            FutureBuilder<PackageInfo>(
              future: _version,
              builder: (context, snapshot) => Text(
                S.current.settingsVersion(snapshot.data?.version ?? ''),
                style: AppType.caption.copyWith(color: colors.ink2),
              ),
            ),
            const SizedBox(height: AppSpace.s6),
          ],
        ),
      ),
    );
  }

  /// "Literata · 18 · nền Kem" — giá trị hiện tại của Hiển thị.
  String _displayValue(ReaderDisplay display) {
    final font = display.font == ReaderFont.serif
        ? S.current.fontSerif
        : S.current.fontSans;
    final size = display.fontSize.round();
    if (display.background == ReaderBackground.system) {
      return S.current.settingsDisplayValue(font, size);
    }
    final bg = switch (display.background) {
      ReaderBackground.light => S.current.bgLight,
      ReaderBackground.sepia => S.current.bgSepia,
      ReaderBackground.dark => S.current.bgDark,
      ReaderBackground.system => S.current.bgSystem,
    };

    // Bảng chữ: "… · nền kem" — tên nền viết thường giữa câu.
    return S.current.settingsDisplayValueBg(font, size, bg.toLowerCase());
  }

  /// DL-01: hai bước, không có Hoàn tác (YC-6.5).
  void _openWipeDialog(int vocabCount) {
    AppDialog.show<void>(
      context: context,
      builder: (dialogContext) => WipeDataDialogStep1(
        vocabCount: vocabCount,
        historyCount: _articles.articles.length,
        onExportFirst: () => VocabExport().run(),
        onContinue: () {
          Navigator.of(dialogContext).pop();
          AppDialog.show<void>(
            context: context,
            barrierDismissible: false,
            builder: (confirmContext) => WipeDataDialogStep2(
              onConfirm: () async {
                Navigator.of(confirmContext).pop();
                await _reset.wipeAll();
                // Về Hôm nay của người mới; bài mẫu quay lại ở thẻ Đọc tiếp.
                navigator.popUntilRoot();
                MainActions.instance.requestTab(MainActions.tabToday);
                AppFeedback.instance.showToast(S.current.wipeDoneToast);
              },
            ),
          );
        },
      ),
    );
  }
}
