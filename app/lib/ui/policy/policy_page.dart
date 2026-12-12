import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:resources/resources.dart';

import '../../app.dart';
import 'bloc/policy_bloc.dart';
import 'bloc/policy_event.dart';

/// ST-04 · Chính sách quyền riêng tư
///
/// Khuôn B. High-fidelity 0.8, ST-04:
///
/// > Phiên bản và ngày hiệu lực ghi ngay đầu, khớp với dòng xác nhận ở Quyền
/// > riêng tư (YC-6.3). Khối tóm tắt ba ý có dấu tích: đủ để hiểu nếu không
/// > đọc hết. Văn bản Be Vietnam Pro 15 / 1,65, tiêu đề đánh số.
///
/// Lời văn trong `app_vi.arb` là BẢN NHÁP minh họa; nội dung thật chờ luật sư
/// (quyết định #56, việc còn mở P1-13).
@RoutePage()
class PolicyPage extends StatefulWidget {
  const PolicyPage({super.key});

  @override
  State<PolicyPage> createState() => _PolicyPageState();
}

class _PolicyPageState extends BasePageState<PolicyPage, PolicyBloc> {
  @override
  void initState() {
    super.initState();
    bloc.add(const PolicyPageInitiated());
  }

  @override
  Widget buildPage(BuildContext context) {
    final colors = context.colors;

    return PushScaffold(
      title: S.current.policyTitle,
      leading: AppIconButton(
        icon: AppIcons.back,
        onTap: () => navigator.pop(),
        semanticsLabel: S.current.a11yBack,
      ),
      child: SingleChildScrollView(
        child: AppGutter(
          vertical: AppSpace.s4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                S.current.policyVersion(
                  PolicyInfo.version,
                  GaplaiFormat.dateFull(PolicyInfo.effectiveFrom),
                ),
                style: AppType.caption.copyWith(color: colors.ink2),
              ),
              const SizedBox(height: AppSpace.s1),
              Text(
                S.current.policyDraftNote(PolicyInfo.version),
                style: AppType.caption.copyWith(color: colors.ink2),
              ),
              const SizedBox(height: AppSpace.s5),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      S.current.policySummaryHeader,
                      style: AppType.label.copyWith(color: colors.ink),
                    ),
                    const SizedBox(height: AppSpace.s2),
                    _SummaryItem(text: S.current.policySummary1),
                    _SummaryItem(text: S.current.policySummary2),
                    _SummaryItem(text: S.current.policySummary3),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s6),
              _Section(
                title: S.current.policyS1Title,
                body: S.current.policyS1Body,
              ),
              _Section(
                title: S.current.policyS2Title,
                body: S.current.policyS2Body,
              ),
              _Section(
                title: S.current.policyS3Title,
                body: S.current.policyS3Body,
              ),
              const SizedBox(height: AppSpace.s6),
            ],
          ),
        ),
      ),
    );
  }
}

/// Một ý tóm tắt, có dấu tích màu [AppColors.ok].
class _SummaryItem extends StatelessWidget {
  const _SummaryItem({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(AppIcons.check, size: AppSize.iconS, color: colors.ok),
          ),
          const SizedBox(width: AppSpace.s2),
          Expanded(
            child: Text(
              text,
              style: AppType.callout.copyWith(color: colors.ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// Một mục có tiêu đề đánh số; văn bản 15 / 1,65.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppType.titleS.copyWith(color: colors.ink)),
          const SizedBox(height: AppSpace.s2),
          Text(
            body,
            style: AppType.bodyS.copyWith(color: colors.ink2, height: 1.65),
          ),
        ],
      ),
    );
  }
}
