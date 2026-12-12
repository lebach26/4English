import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:resources/resources.dart';

import '../../app.dart';
import 'bloc/about_bloc.dart';
import 'bloc/about_event.dart';

/// ST-03 · Giới thiệu và nguồn dữ liệu
///
/// Khuôn B. High-fidelity 0.8, ST-03:
///
/// > Biểu tượng, tên, phiên bản; một câu giá trị. Mỗi nguồn dữ liệu một hàng:
/// > tên và mô tả ngắn (YC-2.11). Giấy phép thành nhãn nhỏ bên phải.
///
/// Màn này là nơi ghi nguồn đúng giấy phép — bắt buộc với từ điển, phát âm,
/// bộ dịch, danh sách từ cốt lõi, bài mẫu và phông chữ.
@RoutePage()
class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends BasePageState<AboutPage, AboutBloc> {
  @override
  void initState() {
    super.initState();
    bloc.add(const AboutPageInitiated());
  }

  @override
  Widget buildPage(BuildContext context) {
    final colors = context.colors;

    return PushScaffold(
      title: S.current.aboutTitle,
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
                SystemCopy.appName,
                style: AppType.display.copyWith(color: colors.ink),
              ),
              // Phiên bản thật của bản cài, không gõ cứng.
              FutureBuilder<PackageInfo>(
                future: PackageInfo.fromPlatform(),
                builder: (context, snapshot) => Text(
                  S.current.aboutVersion(snapshot.data?.version ?? ''),
                  style: AppType.caption.copyWith(color: colors.ink2),
                ),
              ),
              const SizedBox(height: AppSpace.s3),
              Text(
                S.current.aboutTagline,
                style: AppType.bodyS.copyWith(color: colors.ink2),
              ),
              const SizedBox(height: AppSpace.s7),
              Text(
                S.current.aboutSourcesHeader,
                style: AppType.label.copyWith(color: colors.ink),
              ),
              const SizedBox(height: AppSpace.s2),
              SettingsGroup(
                rows: [
                  _SourceRow(
                    label: S.current.aboutDict,
                    value: S.current.aboutDictValue('Wiktionary, FVDP'),
                    license: 'CC BY-SA 3.0 · GPL',
                  ),
                  _SourceRow(
                    label: S.current.aboutAudio,
                    value: S.current.aboutAudioValue,
                  ),
                  _SourceRow(
                    label: S.current.aboutTranslate,
                    value: S.current.aboutTranslateValue,
                  ),
                  _SourceRow(
                    label: S.current.aboutCoreList,
                    value: S.current.aboutCoreListValue,
                  ),
                  _SourceRow(
                    label: S.current.aboutSample,
                    value: S.current.aboutSampleValue,
                  ),
                  _SourceRow(
                    label: S.current.aboutFonts,
                    value: S.current.aboutFontsValue,
                    license: 'OFL',
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s6),
            ],
          ),
        ),
      ),
    );
  }
}

/// Một nguồn dữ liệu: tên, mô tả ngắn, giấy phép là nhãn nhỏ bên phải.
class _SourceRow extends StatelessWidget {
  const _SourceRow({
    required this.label,
    required this.value,
    this.license,
  });

  final String label;
  final String value;
  final String? license;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s4,
        vertical: AppSpace.s3,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppType.body.copyWith(color: colors.ink)),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: AppType.caption.copyWith(color: colors.ink2),
                ),
              ],
            ),
          ),
          if (license != null) ...[
            const SizedBox(width: AppSpace.s3),
            AppTag(label: license!),
          ],
        ],
      ),
    );
  }
}
