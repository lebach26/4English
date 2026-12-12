import 'package:auto_route/auto_route.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';

import '../../app.dart';
import 'bloc/share_extension_bloc.dart';
import 'bloc/share_extension_event.dart';

/// SX-01 · Tiện ích chia sẻ (iPhone)
///
/// High-fidelity 0.8, SX-01:
///
/// > Thanh trên theo kiểu tiện ích của iOS: Hủy, tên ứng dụng, Xong. Thẻ xem
/// > trước bài vừa chia sẻ để người dùng chắc đã chọn đúng. Nói rõ bước tiếp
/// > theo vì iOS KHÔNG cho tiện ích tự mở ứng dụng (ngoại lệ YC-1.1).
///
/// Màn này không gửi sự kiện riêng.
@RoutePage()
class ShareExtensionPage extends StatefulWidget {
  const ShareExtensionPage({super.key});

  @override
  State<ShareExtensionPage> createState() => _ShareExtensionPageState();
}

class _ShareExtensionPageState
    extends BasePageState<ShareExtensionPage, ShareExtensionBloc> {
  @override
  void initState() {
    super.initState();
    bloc.add(const ShareExtensionPageInitiated());
  }

  @override
  Widget buildPage(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              leading: AppButton.text(
                label: SystemCopy.shareExtCancel,
                onPressed: () => navigator.pop(),
              ),
              title: SystemCopy.appName,
              actions: [
                AppButton.text(
                  label: SystemCopy.shareExtDone,
                  onPressed: () => navigator.pop(),
                ),
              ],
            ),
            Expanded(
              child: AppGutter(
                vertical: AppSpace.s6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      SystemCopy.shareExtAdded,
                      style: AppType.title.copyWith(color: colors.ink),
                    ),
                    const SizedBox(height: AppSpace.s4),
                    // Thẻ xem trước bài vừa chia sẻ.
                    AppCard(
                      child: Row(
                        children: [
                          // Phần gốc iOS (Share Extension) chưa được nối:
                          // thẻ xem trước dùng bài mẫu cho tới khi có bài
                          // được chia sẻ thật.
                          const SourceBadge(
                            domain: SampleArticle.domain,
                          ),
                          const SizedBox(width: AppSpace.s3),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  SampleArticle.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppType.titleS
                                      .copyWith(color: colors.ink),
                                ),
                                Text(
                                  SampleArticle.domain,
                                  style: AppType.caption
                                      .copyWith(color: colors.ink2),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      SystemCopy.shareExtBody,
                      style: AppType.bodyS.copyWith(color: colors.ink2),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
