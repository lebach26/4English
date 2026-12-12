import 'package:auto_route/auto_route.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:resources/resources.dart';

import '../../app.dart';
import 'bloc/quick_open_bloc.dart';
import 'bloc/quick_open_event.dart';

/// Màn Mở bài nhanh (mở từ ST-01 · Cài đặt → "Mở bài nhanh").
///
/// Khuôn B (màn đẩy vào), đồng nhất với các hàng khác trong Cài đặt: có nút
/// quay lại rõ ràng, không bắt buộc phải chọn mới thoát được.
///
/// Lệch nhẹ với thiết kế: Hệ thống thiết kế 0.3.1 mô tả đây là tấm trượt chọn
/// xong tự đóng. Đổi sang màn đẩy vào để nhất quán với Hiển thị và Quyền
/// riêng tư, và để có lối thoát rõ ràng khi người dùng không muốn đổi.
///
/// > Chọn cách mở bài bằng link khi không dùng nút Chia sẻ. Chạm là đổi ngay;
/// > Hôm nay đổi theo ngay (YC-8.6).
@RoutePage()
class QuickOpenPage extends StatefulWidget {
  const QuickOpenPage({super.key});

  @override
  State<QuickOpenPage> createState() => _QuickOpenPageState();
}

class _QuickOpenPageState extends BasePageState<QuickOpenPage, QuickOpenBloc> {
  final _settings = GetIt.instance.get<SettingsRepository>();

  @override
  void initState() {
    super.initState();
    bloc.add(const QuickOpenPageInitiated());
  }

  void _choose(QuickOpenMode mode) {
    _settings.update((s) => s.copyWith(quickOpen: mode));
  }

  @override
  Widget buildPage(BuildContext context) {
    final colors = context.colors;

    return PushScaffold(
      title: S.current.quickOpenTitle,
      leading: AppIconButton(
        icon: AppIcons.back,
        onTap: () => navigator.pop(),
        semanticsLabel: S.current.a11yBack,
      ),
      child: StreamBuilder<AppSettings>(
        stream: _settings.watch(),
        initialData: _settings.current,
        builder: (context, snapshot) {
          final isFab = (snapshot.data ?? _settings.current).quickOpen ==
              QuickOpenMode.fab;

          return SingleChildScrollView(
            child: AppGutter(
              vertical: AppSpace.s4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    S.current.quickOpenIntro,
                    style: AppType.bodyS.copyWith(color: colors.ink2),
                  ),
                  const SizedBox(height: AppSpace.s4),
                  ChoiceRow(
                    label: S.current.quickOpenFab,
                    description: S.current.quickOpenFabDesc,
                    isSelected: isFab,
                    onTap: () => _choose(QuickOpenMode.fab),
                  ),
                  ChoiceRow(
                    label: S.current.quickOpenField,
                    description: S.current.quickOpenFieldDesc,
                    isSelected: !isFab,
                    onTap: () => _choose(QuickOpenMode.field),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
