import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:resources/resources.dart';

import '../../app.dart';
import '../history/history_tab.dart';
import '../popups/open_link_sheet.dart';
import '../today/today_tab.dart';
import '../vocab_book/vocab_book_tab.dart';
import 'bloc/main_bloc.dart';
import 'bloc/main_event.dart';

/// Màn vỏ ba tab — khuôn A của Hệ thống thiết kế 0.3.1.
///
/// > Hôm nay · Sổ từ · Lịch sử. Nút nổi 58 cách phải 16, cách thanh dưới 16.
///
/// Bản 0 KHÔNG có tab Cài đặt: vào Cài đặt bằng nút bánh răng ở đầu màn Hôm
/// nay. Mỗi tab giữ vị trí cuộn riêng ([IndexedStack]); đổi tab thì nội dung
/// mờ dần 150 ms ([AppMotion.tab]).
///
/// - "Mở bài nhanh" (YC-8.6): nút nổi ở cả ba tab, hoặc ô dán link trên Hôm
///   nay — đổi ở Cài đặt có hiệu lực ngay.
/// - Nút nổi có chữ "Mở bài" cho tới khi người dùng tự mở bài đầu tiên (#61).
/// - Thanh Hoàn tác nằm trên thanh dưới; nút nổi dịch lên cùng lúc.
/// - Back trên Android: ở Sổ từ hoặc Lịch sử thì về Hôm nay; ở Hôm nay thì
///   thoát (bảng chuyển màn).
@RoutePage()
class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends BasePageState<MainPage, MainBloc>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fadeController = AnimationController(
    vsync: this,
    duration: AppMotion.tab,
    value: 1,
  );

  late final Animation<double> _fade = CurvedAnimation(
    parent: _fadeController,
    curve: AppMotion.standard,
  );

  final _settings = GetIt.instance.get<SettingsRepository>();
  final List<StreamSubscription<Object?>> _subscriptions = [];

  int _currentIndex = MainActions.tabToday;

  @override
  void initState() {
    super.initState();
    bloc.add(const MainPageInitiated());
    _subscriptions
      ..add(MainActions.instance.selectTabRequests.listen(_selectTab))
      ..add(MainActions.instance.openLinkSheetRequests.listen((_) {
        _selectTab(MainActions.tabToday);
        if (_settings.current.quickOpen == QuickOpenMode.fab) {
          _openLinkSheet();
        }
      }));
  }

  @override
  void dispose() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget buildPage(BuildContext context) {
    return PopScope(
      canPop: _currentIndex == MainActions.tabToday,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _selectTab(MainActions.tabToday);
        }
      },
      child: StreamBuilder<AppSettings>(
        stream: _settings.watch(),
        initialData: _settings.current,
        builder: (context, snapshot) {
          final settings = snapshot.data ?? _settings.current;
          final useFab = settings.quickOpen == QuickOpenMode.fab;

          return ValueListenableBuilder<UndoRequest?>(
            valueListenable: AppFeedback.instance.undo,
            builder: (context, undo, _) => TabScaffold(
              isUndoVisible: undo != null,
              undoBar: const UndoHost(),
              bottomNavigationBar: AppBottomNav(
                semanticsLabel: S.current.navA11y,
                currentIndex: _currentIndex,
                onTap: _selectTab,
                items: [
                  AppNavItem(icon: AppIcons.today, label: S.current.navToday),
                  AppNavItem(icon: AppIcons.book, label: S.current.navVocab),
                  AppNavItem(icon: AppIcons.clock, label: S.current.navHistory),
                ],
              ),
              fab: useFab
                  ? AppFab(
                      semanticsLabel: S.current.fabA11y,
                      // Có chữ cho tới lần đầu người dùng tự mở bài (#61); từ
                      // cỡ chữ 1,5 chỉ còn dấu + (AppFab tự xử lý).
                      label: settings.hasOpenedOwnArticle
                          ? null
                          : S.current.fabLabel,
                      onTap: _openLinkSheet,
                    )
                  : null,
              // Đổi tab: nội dung mờ dần 0 → 1 trong 150 ms. Dùng
              // [IndexedStack] để mỗi tab giữ vị trí cuộn riêng.
              child: FadeTransition(
                opacity: _fade,
                child: IndexedStack(
                  index: _currentIndex,
                  children: const [
                    TodayTab(),
                    VocabBookTab(),
                    HistoryTab(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _selectTab(int index) {
    if (!mounted || index == _currentIndex) {
      return;
    }

    setState(() => _currentIndex = index);
    _fadeController.forward(from: context.reduceMotion ? 1 : 0);
  }

  /// LN-01 · Mở bài — tấm trượt từ nút +, mở được từ bất kỳ tab nào.
  void _openLinkSheet() {
    AppBottomSheet.show<void>(
      context: context,
      builder: (_) => const OpenLinkSheet(),
    );
  }
}
