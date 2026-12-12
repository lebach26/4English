import 'package:flutter/material.dart';

import '../../app.dart';

/// Gaplai Design System — các khối của chế độ đọc ngoài đoạn văn
///
/// Hệ thống thiết kế 0.3.1, thành phần gốc `ReaderBlock` (YC-1.5a):
///
/// | Khối | Tra | Tô | Hiển thị |
/// |---|---|---|---|
/// | Tiêu đề phụ | Có | Có | Literata 20/28, 600 |
/// | Danh sách, trích dẫn | Có | Có | `readBody` theo cỡ người dùng; trích dẫn có vạch trái 3 `rule` |
/// | Bảng | Có | Có | Cuộn ngang trong khung riêng; đường kẻ `rule` |
/// | Ảnh | — | — | Tải khi cuộn tới gần; giữ chỗ theo tỷ lệ; lỗi thì khung nét đứt kèm `imageOffline`; chú thích `caption` |
class ReaderHeadingStyle {
  const ReaderHeadingStyle._();

  static const double fontSize = 20;
  static const double lineHeight = 28 / 20;

  /// Tiêu đề phụ không theo cỡ chữ người dùng chọn.
  static TextStyle of(TextStyle body) => body.copyWith(
        fontSize: fontSize,
        height: lineHeight,
        fontWeight: FontWeight.w600,
      );
}

/// Mục danh sách: dấu "•" hoặc số thứ tự, thụt theo độ sâu lồng.
class ReaderListItem extends StatelessWidget {
  const ReaderListItem({
    required this.child,
    required this.style,
    this.ordinal,
    this.level = 0,
    super.key,
  });

  final Widget child;
  final TextStyle style;
  final int? ordinal;
  final int level;

  static const double _markerWidth = 28;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: _markerWidth * level.clamp(0, 4)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _markerWidth,
            child: ExcludeSemantics(
              child: Text(
                ordinal == null ? '•' : '$ordinal.',
                style: style.copyWith(color: context.colors.ink2),
              ),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// Trích dẫn tra được: vạch trái 3 px màu [AppColors.rule].
class ReaderQuoteFrame extends StatelessWidget {
  const ReaderQuoteFrame({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: AppSpace.s3),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(
            color: context.colors.rule,
            width: AppBorder.progress,
          ),
        ),
      ),
      child: child,
    );
  }
}

/// Bảng trong bài: cuộn ngang trong khung riêng, đường kẻ [AppColors.rule];
/// chữ trong ô vẫn tra được.
class ReaderTableFrame extends StatelessWidget {
  const ReaderTableFrame({required this.rows, super.key});

  /// Ô đã dựng sẵn (thường là [ReaderParagraph]); `null` là ô trống.
  final List<List<Widget?>> rows;

  /// Ô rộng tối đa — chữ dài xuống dòng thay vì kéo cả bảng thành một dòng.
  static const double maxCellWidth = 240;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final columns = rows.fold<int>(0, (m, r) => r.length > m ? r.length : m);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s3 + 2),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Table(
          defaultColumnWidth: const IntrinsicColumnWidth(),
          border: TableBorder.all(color: colors.rule),
          children: [
            for (final row in rows)
              TableRow(
                children: [
                  for (var c = 0; c < columns; c++)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: maxCellWidth),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpace.s2,
                          AppSpace.s2,
                          AppSpace.s2,
                          0,
                        ),
                        child: (c < row.length ? row[c] : null) ??
                            const SizedBox.shrink(),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Ảnh trong bài (YC-1.5a, YC-1.10):
///
/// - Chỉ tải khi cuộn tới gần (cách mép màn không quá một màn hình).
/// - Giữ chỗ đúng tỉ lệ ngay từ đầu để bài không bị xô khi ảnh hiện.
/// - Không lưu ảnh xuống máy: chỉ dùng bộ nhớ đệm trong RAM của Flutter.
/// - Không tải được (mất mạng): khung nét đứt kèm [failedLabel].
class ReaderImage extends StatefulWidget {
  const ReaderImage({
    required this.src,
    required this.aspectRatio,
    required this.failedLabel,
    this.caption = '',
    super.key,
  });

  final String src;
  final double aspectRatio;
  final String caption;

  /// `imageOffline` = "Ảnh không tải được khi mất mạng".
  final String failedLabel;

  @override
  State<ReaderImage> createState() => _ReaderImageState();
}

class _ReaderImageState extends State<ReaderImage> {
  bool _shouldLoad = false;
  ScrollPosition? _position;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _position?.removeListener(_check);
      _position = position;
      if (!_shouldLoad) {
        _position?.addListener(_check);
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    _position?.removeListener(_check);
    super.dispose();
  }

  void _check() {
    if (_shouldLoad || !mounted) {
      return;
    }
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) {
      return;
    }
    final screen = MediaQuery.sizeOf(context).height;
    final top = box.localToGlobal(Offset.zero).dy;
    final bottom = top + box.size.height;
    if (bottom > -screen && top < screen * 2) {
      _position?.removeListener(_check);
      setState(() => _shouldLoad = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final placeholder = ColoredBox(color: colors.surface);
    final media = MediaQuery.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s3 + 2),
      child: Semantics(
        image: true,
        label: widget.caption.isEmpty ? null : widget.caption,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.control),
              child: AspectRatio(
                aspectRatio: widget.aspectRatio,
                child: !_shouldLoad
                    ? placeholder
                    : Image.network(
                        widget.src,
                        fit: BoxFit.cover,
                        // Ảnh lớn không cần giải mã hết độ phân giải.
                        cacheWidth:
                            (media.size.width * media.devicePixelRatio).round(),
                        loadingBuilder: (context, child, progress) =>
                            progress == null ? child : placeholder,
                        errorBuilder: (context, error, stack) =>
                            ReaderImageFailed(label: widget.failedLabel),
                      ),
              ),
            ),
            if (widget.caption.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s1),
              ExcludeSemantics(
                child: Text(
                  widget.caption,
                  style: AppType.caption.copyWith(color: colors.ink2),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Khung nét đứt thay cho ảnh không tải được — cùng kích thước khung ảnh.
class ReaderImageFailed extends StatelessWidget {
  const ReaderImageFailed({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return CustomPaint(
      painter: _DashedBorderPainter(color: colors.rule),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(AppIcons.wifi, size: AppSize.iconXs, color: colors.ink2),
              const SizedBox(width: AppSpace.s2),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppType.caption.copyWith(color: colors.ink2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color});

  final Color color;

  static const double _dash = 6;
  static const double _gap = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(0.5),
        const Radius.circular(AppRadius.control),
      ));
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + _dash), paint);
        distance += _dash + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}
