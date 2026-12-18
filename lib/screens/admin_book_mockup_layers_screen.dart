import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

class AdminBookMockupLayersScreen extends StatefulWidget {
  const AdminBookMockupLayersScreen({super.key});

  @override
  State<AdminBookMockupLayersScreen> createState() =>
      _AdminBookMockupLayersScreenState();
}

class _AdminBookMockupLayersScreenState
    extends State<AdminBookMockupLayersScreen> {
  static const _layerInfo = <String, ({String title, String detail, IconData icon})>{
    'uprightCover': (
      title: '۱. روی جلد کتاب عمودی',
      detail: 'تصویر مستقل سطح جلویی کتاب ایستاده',
      icon: Icons.book,
    ),
    'uprightSpine': (
      title: '۲. عطف کتاب عمودی',
      detail: 'تصویر مستقل عطف کتاب ایستاده',
      icon: Icons.view_sidebar,
    ),
    'stackCover': (
      title: '۳. روی جلد کتاب‌های افقی',
      detail: 'تصویر مشترک سطح جلد سه کتاب خوابیده',
      icon: Icons.layers,
    ),
    'stackSpine': (
      title: '۴. عطف کتاب‌های افقی',
      detail: 'تصویر مستقل عطف سه کتاب خوابیده',
      icon: Icons.view_agenda,
    ),
  };

  final Map<String, ui.Image?> _images = {
    'uprightCover': null,
    'uprightSpine': null,
    'stackCover': null,
    'stackSpine': null,
  };
  final _previewKey = GlobalKey();
  bool _busy = false;
  String? _message;
  String _fileName = 'book_mockup_four_layers';
  bool _rtl = true;

  @override
  void dispose() {
    for (final image in _images.values) {
      image?.dispose();
    }
    super.dispose();
  }

  Future<void> _pickLayer(String key) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
      allowMultiple: false,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final bytes = result.files.single.bytes;
    if (bytes == null) {
      setState(() => _message = 'خواندن تصویر انتخاب‌شده ناموفق بود.');
      return;
    }

    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      final previous = _images[key];
      setState(() {
        _images[key] = frame.image;
        _fileName = result.files.single.name.replaceAll(RegExp(r'\.[^.]+$'), '');
        _message = null;
      });
      previous?.dispose();
    } catch (error) {
      if (mounted) setState(() => _message = 'تصویر قابل خواندن نیست: $error');
    }
  }

  void _removeLayer(String key) {
    final previous = _images[key];
    setState(() {
      _images[key] = null;
      _message = 'تصویر این لایه حذف شد؛ سه لایهٔ دیگر بدون تغییر باقی ماندند.';
    });
    previous?.dispose();
  }

  Future<void> _savePng() async {
    if (_images.values.every((image) => image == null) || _busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await WidgetsBinding.instance.endOfFrame;
      final object = _previewKey.currentContext?.findRenderObject();
      if (object is! RenderRepaintBoundary) {
        throw StateError('پیش‌نمایش هنوز آماده نیست.');
      }
      final image = await object.toImage(pixelRatio: 3);
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) throw StateError('ساخت تصویر PNG ناموفق بود.');
        await FileSaver.instance.saveFile(
          name: _fileName + '_four_layers',
          bytes: data.buffer.asUint8List(),
          fileExtension: 'png',
          mimeType: MimeType.png,
        );
      } finally {
        image.dispose();
      }
      if (mounted) setState(() => _message = 'خروجی PNG چهارلایه ذخیره شد.');
    } catch (error) {
      if (mounted) setState(() => _message = 'ذخیره‌سازی ناموفق بود: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _layerCard(String key) {
    final info = _layerInfo[key]!;
    final image = _images[key];
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 58,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: image == null
                  ? Icon(info.icon, size: 28)
                  : RawImage(image: image, fit: BoxFit.cover),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(info.title,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    image == null ? info.detail : 'تصویر این لایه بارگذاری شده است',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'انتخاب تصویر',
              onPressed: _busy ? null : () => _pickLayer(key),
              icon: const Icon(Icons.upload_file),
            ),
            if (image != null)
              IconButton(
                tooltip: 'حذف تصویر این لایه',
                onPressed: _busy ? null : () => _removeLayer(key),
                icon: const Icon(Icons.close),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasAnyImage = _images.values.any((image) => image != null);
    return Scaffold(
      appBar: AppBar(
        title: const Text('کارگاه موکاپ چهارلایه'),
        centerTitle: true,
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'چهار تصویر مستقل؛ یک صحنهٔ ثابت',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'هر تصویر فقط روی سطح مربوط به خودش قرار می‌گیرد. '
                          'تعویض یا حذف یک تصویر، سه لایهٔ دیگر را تغییر نمی‌دهد. '
                          'برای آزمایش می‌توانید فقط یک یا چند لایه را بارگذاری کنید.',
                        ),
                        const SizedBox(height: 12),
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(
                              value: true,
                              label: Text('راست‌صحافی'),
                              icon: Icon(Icons.format_textdirection_r_to_l),
                            ),
                            ButtonSegment(
                              value: false,
                              label: Text('چپ‌صحافی'),
                              icon: Icon(Icons.format_textdirection_l_to_r),
                            ),
                          ],
                          selected: <bool>{_rtl},
                          onSelectionChanged: (value) =>
                              setState(() => _rtl = value.first),
                        ),
                        const SizedBox(height: 10),
                        for (final key in _layerInfo.keys) _layerCard(key),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Text(
                          'پیش‌نمایش چهارلایه',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'سه کتاب افقی روی هم و یک کتاب عمودی روی آن‌ها؛ '
                          'سطوح جلد و عطف از چهار تصویر مستقل تغذیه می‌شوند.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: FittedBox(
                            fit: BoxFit.contain,
                            child: RepaintBoundary(
                              key: _previewKey,
                              child: CustomPaint(
                                size: const Size(760, 540),
                                painter: _FourLayerPainter(
                                  uprightCover: _images['uprightCover'],
                                  uprightSpine: _images['uprightSpine'],
                                  stackCover: _images['stackCover'],
                                  stackSpine: _images['stackSpine'],
                                  rtl: _rtl,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: !hasAnyImage || _busy ? null : _savePng,
                          icon: _busy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2),
                                )
                              : const Icon(Icons.save_alt),
                          label: Text(_busy
                              ? 'در حال ساخت PNG...'
                              : 'ذخیره خروجی PNG با زمینه شفاف'),
                        ),
                        if (_message != null) ...[
                          const SizedBox(height: 10),
                          SelectableText(_message!,
                              textAlign: TextAlign.center),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FourLayerPainter extends CustomPainter {
  const _FourLayerPainter({
    required this.uprightCover,
    required this.uprightSpine,
    required this.stackCover,
    required this.stackSpine,
    required this.rtl,
  });

  final ui.Image? uprightCover;
  final ui.Image? uprightSpine;
  final ui.Image? stackCover;
  final ui.Image? stackSpine;
  final bool rtl;

  static const _ink = Color(0x88312620);
  static const _paper = Color(0xFFE9E1D4);
  static const _paperShade = Color(0xFFBFB4A3);

  @override
  void paint(Canvas canvas, Size size) {
    // The scene is deliberately drawn as volumes, not as four flat polygons.
    final shadow = Paint()
      ..color = const Color(0x55000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 17);
    canvas.drawOval(const Rect.fromLTWH(105, 424, 565, 64), shadow);

    // Draw from the bottom book upwards so every volume has a real overlap.
    _drawHorizontalBook(canvas, 0);
    _drawHorizontalBook(canvas, 1);
    _drawHorizontalBook(canvas, 2);
    _drawUprightBook(canvas);
  }

  void _drawHorizontalBook(Canvas canvas, int index) {
    final lift = index * 31.0;
    final shift = <double>[-17, 18, -3][index];

    // Top board: a shallow perspective plane with gently softened corners.
    final a = Offset(145 + shift, 270 - lift);
    final b = Offset(500 + shift, 244 - lift);
    final c = Offset(620 + shift, 310 - lift);
    final d = Offset(263 + shift, 341 - lift);

    // The page block is visible beneath the fore-edge and has its own bevel.
    final pagePath = Path()
      ..moveTo(d.dx, d.dy)
      ..lineTo(c.dx, c.dy)
      ..lineTo(c.dx, c.dy + 20)
      ..quadraticBezierTo(
        (c.dx + d.dx) / 2 + 5, (c.dy + d.dy) / 2 + 23,
        d.dx, d.dy + 20,
      )
      ..close();
    canvas.drawPath(pagePath, Paint()..color = _paperShade);
    canvas.drawPath(
      pagePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = _ink,
    );

    // Fine page lines follow the perspective of the fore-edge.
    final linePaint = Paint()
      ..color = const Color(0x668D8273)
      ..strokeWidth = .75;
    for (var i = 1; i < 17; i++) {
      final t = i / 17;
      final p = Offset.lerp(d, c, t)!;
      canvas.drawLine(
        Offset(p.dx, p.dy + 3.0),
        Offset(p.dx, p.dy + 16.0),
        linePaint,
      );
    }

    final coverPath = Path()
      ..moveTo(a.dx + 5, a.dy + 1)
      ..quadraticBezierTo(a.dx, a.dy - 2, a.dx + 9, a.dy - 3)
      ..lineTo(b.dx - 8, b.dy - 2)
      ..quadraticBezierTo(b.dx + 3, b.dy - 1, b.dx + 5, b.dy + 6)
      ..lineTo(c.dx - 3, c.dy - 4)
      ..quadraticBezierTo(c.dx + 3, c.dy + 1, c.dx - 3, c.dy + 8)
      ..lineTo(d.dx + 6, d.dy + 4)
      ..quadraticBezierTo(d.dx - 3, d.dy + 1, d.dx + 5, d.dy - 6)
      ..close();
    _texturedQuad(canvas, [a, b, c, d], coverPath, stackCover,
        const Color(0xFF665447));

    // The spine is a rounded, curved volume, not a rectangular strip.
    final spinePath = Path()
      ..moveTo(d.dx + 2, d.dy + 2)
      ..quadraticBezierTo(
        (d.dx + c.dx) / 2, (d.dy + c.dy) / 2 + 8,
        c.dx - 2, c.dy + 1,
      )
      ..lineTo(c.dx - 2, c.dy + 20)
      ..quadraticBezierTo(
        (d.dx + c.dx) / 2, (d.dy + c.dy) / 2 + 28,
        d.dx + 1, d.dy + 20,
      )
      ..close();
    _surfacePath(canvas, spinePath, stackSpine, const Color(0xFF46372E));
    _strokePath(canvas, coverPath, 1.3);
    _strokePath(canvas, spinePath, 1.15);

    // Soft reflected light along the rounded spine gives it a curved profile.
    final spineHighlight = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x33FFFFFF);
    final highlight = Path()
      ..moveTo(d.dx + 7, d.dy + 4)
      ..quadraticBezierTo(
        (d.dx + c.dx) / 2, (d.dy + c.dy) / 2 + 10,
        c.dx - 8, c.dy + 3,
      );
    canvas.drawPath(highlight, spineHighlight);
    _drawPageCorner(canvas, d, c);
  }

  void _drawUprightBook(Canvas canvas) {
    // Mirrored layouts preserve the binding direction while keeping the book
    // planted on the top cover. Its top recedes and the lower edge leans back.
    final front = rtl
        ? const <Offset>[
            Offset(380, 46), Offset(532, 78),
            Offset(516, 245), Offset(365, 211),
          ]
        : const <Offset>[
            Offset(368, 78), Offset(520, 46),
            Offset(535, 211), Offset(383, 245),
          ];
    final spine = rtl
        ? const <Offset>[
            Offset(346, 68), Offset(380, 46),
            Offset(365, 211), Offset(333, 232),
          ]
        : const <Offset>[
            Offset(520, 46), Offset(554, 68),
            Offset(567, 232), Offset(535, 211),
          ];

    // Bottom board thickness touches the top book and casts a contact shadow.
    final bottom = rtl
        ? const <Offset>[
            Offset(333, 232), Offset(365, 211),
            Offset(516, 245), Offset(486, 266),
          ]
        : const <Offset>[
            Offset(383, 245), Offset(535, 211),
            Offset(567, 232), Offset(416, 266),
          ];
    final contact = Paint()
      ..color = const Color(0x66000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawOval(const Rect.fromLTWH(335, 235, 220, 32), contact);

    final bottomPath = _roundedQuad(bottom, 3.5);
    _surfacePath(canvas, bottomPath, null, _paperShade);

    final spinePath = _roundedQuad(spine, 5);
    _surfacePath(canvas, spinePath, uprightSpine, const Color(0xFF46372E));

    final frontPath = _roundedQuad(front, 5);
    _texturedQuad(canvas, front, frontPath, uprightCover,
        const Color(0xFF665447));

    // Subtle page-block striations and edge highlights make the board legible.
    final edge = Paint()
      ..color = const Color(0x668D8273)
      ..strokeWidth = .8;
    for (var i = 1; i < 12; i++) {
      final t = i / 12;
      final p = Offset.lerp(bottom[0], bottom[3], t)!;
      canvas.drawLine(p, p + const Offset(2, 4), edge);
    }
    _strokePath(canvas, bottomPath, 1.2);
    _strokePath(canvas, spinePath, 1.25);
    _strokePath(canvas, frontPath, 1.3);

    final gloss = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x30FFFFFF);
    final glossPath = Path()
      ..moveTo(front[0].dx + 9, front[0].dy + 8)
      ..quadraticBezierTo(
        (front[0].dx + front[1].dx) / 2,
        (front[0].dy + front[1].dy) / 2 - 1,
        front[1].dx - 10,
        front[1].dy + 9,
      );
    canvas.drawPath(glossPath, gloss);
  }

  Path _roundedQuad(List<Offset> p, double radius) {
    final path = Path();
    for (var i = 0; i < p.length; i++) {
      final current = p[i];
      final previous = p[(i + p.length - 1) % p.length];
      final next = p[(i + 1) % p.length];
      final before = Offset.lerp(current, previous, radius / 24)!;
      final after = Offset.lerp(current, next, radius / 24)!;
      if (i == 0) {
        path.moveTo(before.dx, before.dy);
      } else {
        path.lineTo(before.dx, before.dy);
      }
      path.quadraticBezierTo(current.dx, current.dy, after.dx, after.dy);
    }
    path.close();
    return path;
  }

  void _texturedQuad(
    Canvas canvas,
    List<Offset> points,
    Path clip,
    ui.Image? image,
    Color fallback,
  ) {
    if (image == null) {
      canvas.drawPath(clip, Paint()..color = fallback);
      return;
    }
    final w = image.width.toDouble();
    final h = image.height.toDouble();
    final vertices = ui.Vertices(
      ui.VertexMode.triangles,
      [
        points[0], points[1], points[2],
        points[0], points[2], points[3],
      ],
      textureCoordinates: [
        const Offset(0, 0), Offset(w, 0), Offset(w, h),
        const Offset(0, 0), Offset(w, h), Offset(0, h),
      ],
    );
    final shader = ui.ImageShader(
      image,
      ui.TileMode.clamp,
      ui.TileMode.clamp,
      Float64List.fromList([
        1, 0, 0, 0,
        0, 1, 0, 0,
        0, 0, 1, 0,
        0, 0, 0, 1,
      ]),
    );
    canvas.save();
    canvas.clipPath(clip);
    canvas.drawVertices(vertices, ui.BlendMode.srcOver, Paint()..shader = shader);
    canvas.restore();
  }

  void _surfacePath(
    Canvas canvas,
    Path path,
    ui.Image? image,
    Color fallback,
  ) {
    canvas.drawPath(path, Paint()..color = fallback);
    if (image == null) return;
    final bounds = path.getBounds();
    final src = Rect.fromLTWH(
      0, 0, image.width.toDouble(), image.height.toDouble(),
    );
    final dst = bounds;
    canvas.save();
    canvas.clipPath(path);
    canvas.drawImageRect(
      image,
      src,
      dst,
      Paint()..filterQuality = FilterQuality.high,
    );
    canvas.restore();
  }

  void _strokePath(Canvas canvas, Path path, double width) {
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeJoin = StrokeJoin.round
        ..color = _ink,
    );
  }

  void _drawPageCorner(Canvas canvas, Offset left, Offset right) {
    final p = Paint()
      ..color = const Color(0x55FFFFFF)
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(left.dx + 5, left.dy + 9),
      Offset(right.dx - 5, right.dy + 9),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant _FourLayerPainter old) =>
      old.uprightCover != uprightCover ||
      old.uprightSpine != uprightSpine ||
      old.stackCover != stackCover ||
      old.stackSpine != stackSpine ||
      old.rtl != rtl;
}
