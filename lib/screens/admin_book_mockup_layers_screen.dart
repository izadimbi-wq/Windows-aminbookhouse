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

  static const _outline = Color(0xAA29231F);
  static const _paper = Color(0xFFE9E0D1);

  @override
  void paint(Canvas canvas, Size size) {
    // All coordinates are authored in a 760 × 540 transparent scene.
    final shadow = Paint()
      ..color = const Color(0x66000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
    canvas.drawOval(
      const Rect.fromLTWH(112, 414, 550, 76),
      shadow,
    );

    // Bottom, middle and top horizontal books. The same two horizontal
    // textures are reused on these three books; the two upright textures
    // remain entirely independent from them.
    _drawHorizontalBook(canvas, 0, 0);
    _drawHorizontalBook(canvas, 1, 0);
    _drawHorizontalBook(canvas, 2, 0);

    // Upright volume is drawn last so it visually rests on the top book.
    _drawUprightBook(canvas);
  }

  void _drawHorizontalBook(Canvas canvas, int index, double ignored) {
    final y = 332.0 - index * 34.0;
    final dx = <double>[-18, 20, -4][index];
    final cover = <Offset>[
      Offset(155 + dx, y - 92),
      Offset(510 + dx, y - 116),
      Offset(606 + dx, y - 58),
      Offset(248 + dx, y - 30),
    ];
    final spine = <Offset>[
      Offset(248 + dx, y - 30),
      Offset(606 + dx, y - 58),
      Offset(606 + dx, y - 38),
      Offset(248 + dx, y - 10),
    ];
    final outer = <Offset>[
      Offset(155 + dx, y - 92),
      Offset(248 + dx, y - 30),
      Offset(248 + dx, y - 10),
      Offset(155 + dx, y - 72),
    ];

    _surface(canvas, cover, stackCover, const Color(0xFF67594D));
    _surface(canvas, spine, stackSpine, const Color(0xFF4A3C32));
    _surface(canvas, outer, null, _paper);
    _stroke(canvas, cover);
    _stroke(canvas, spine);
    _stroke(canvas, outer);
    _pageEdge(canvas, Offset(248 + dx, y - 10), Offset(606 + dx, y - 38));
  }

  void _drawUprightBook(Canvas canvas) {
    // The upright volume is planted on the top horizontal book. Its
    // top edge is shifted right and its lower edge leans slightly left,
    // creating a visible three-quarter standing pose.
    final front = rtl
        ? const <Offset>[
            Offset(390, 35),
            Offset(540, 72),
            Offset(520, 215),
            Offset(370, 185),
          ]
        : const <Offset>[
            Offset(360, 72),
            Offset(510, 35),
            Offset(490, 185),
            Offset(340, 215),
          ];
    final spine = rtl
        ? const <Offset>[
            Offset(360, 55),
            Offset(390, 35),
            Offset(370, 185),
            Offset(340, 205),
          ]
        : const <Offset>[
            Offset(510, 35),
            Offset(540, 55),
            Offset(520, 205),
            Offset(490, 185),
          ];
    // Bottom board thickness follows the plane of the upper horizontal
    // book so the standing book visibly rests on it.
    final pageEdge = rtl
        ? const <Offset>[
            Offset(340, 205),
            Offset(370, 185),
            Offset(520, 215),
            Offset(490, 240),
          ]
        : const <Offset>[
            Offset(340, 215),
            Offset(490, 185),
            Offset(520, 205),
            Offset(370, 240),
          ];

    _surface(canvas, pageEdge, null, _paper);
    _surface(canvas, spine, uprightSpine, const Color(0xFF4A3C32));
    _surface(canvas, front, uprightCover, const Color(0xFF67594D));
    _stroke(canvas, pageEdge);
    _stroke(canvas, spine);
    _stroke(canvas, front);
  }

  void _surface(
    Canvas canvas,
    List<Offset> points,
    ui.Image? image,
    Color fallback,
  ) {
    final path = Path()..addPolygon(points, true);
    if (image == null) {
      canvas.drawPath(path, Paint()..color = fallback);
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
        const Offset(0, 0),
        Offset(w, 0),
        Offset(w, h),
        const Offset(0, 0),
        Offset(w, h),
        Offset(0, h),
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
    canvas.clipPath(path);
    canvas.drawVertices(
      vertices,
      ui.BlendMode.srcOver,
      Paint()..shader = shader,
    );
    canvas.restore();
  }

  void _stroke(Canvas canvas, List<Offset> points) {
    final path = Path()..addPolygon(points, true);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = _outline,
    );
  }

  void _pageEdge(Canvas canvas, Offset a, Offset b) {
    final paint = Paint()
      ..color = const Color(0x55A99D8A)
      ..strokeWidth = .8;
    for (var i = 1; i < 13; i++) {
      final t = i / 13;
      final start = Offset.lerp(a, b, t)!;
      final end = start + const Offset(0, 3.5);
      canvas.drawLine(start, end, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _FourLayerPainter old) =>
      old.uprightCover != uprightCover ||
      old.uprightSpine != uprightSpine ||
      old.stackCover != stackCover ||
      old.stackSpine != stackSpine ||
      old.rtl != rtl;
}
