import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

class AdminBookMockupScreen extends StatefulWidget {
  const AdminBookMockupScreen({super.key});
  @override
  State<AdminBookMockupScreen> createState() => _AdminBookMockupScreenState();
}

class _AdminBookMockupScreenState extends State<AdminBookMockupScreen> {
  final _previewKey = GlobalKey();
  final _spineController = TextEditingController(text: '1.20');
  final _pagesController = TextEditingController(text: '200');
  Uint8List? _coverBytes;
  ui.Image? _cover;
  String _fileName = 'book_mockup';
  bool _rtl = true, _busy = false;
  String _cut = 'roqei';
  int _scene = 2, _background = 0;
  String? _message;

  static const Map<String, ({String label, double width, double height})> _cuts = {
    'pocket': (label: 'جیبی', width: 10.5, height: 17.5),
    'paltoei': (label: 'پالتویی', width: 12, height: 19),
    'roqei': (label: 'رقعی', width: 14, height: 21),
    'vaziri': (label: 'وزیری', width: 17, height: 24),
  };
  double get _bookWidthCm => _cuts[_cut]!.width;
  double get _bookHeightCm => _cuts[_cut]!.height;
  double get _spineCm {
    final n = double.tryParse(_spineController.text.trim().replaceAll(',', '.'));
    return n == null || !n.isFinite ? 1.2 : n.clamp(0.2, 5.0).toDouble();
  }
  Color get _backgroundColor => switch (_background) {
    1 => const Color(0xFFE8E0D4),
    2 => const Color(0xFF263445),
    3 => Colors.white,
    _ => Colors.transparent,
  };

  @override
  void dispose() {
    _spineController.dispose();
    _pagesController.dispose();
    _cover?.dispose();
    super.dispose();
  }

  Future<void> _pickCover() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    final bytes = file.bytes;
    if (bytes == null) {
      setState(() => _message = 'خواندن تصویر انتخاب‌شده ناموفق بود.');
      return;
    }
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) { frame.image.dispose(); return; }
      final previous = _cover;
      setState(() {
        _coverBytes = bytes;
        _cover = frame.image;
        _fileName = file.name.replaceAll(RegExp(r'\.[^.]+$'), '');
        _message = null;
      });
      previous?.dispose();
    } catch (e) {
      if (mounted) setState(() => _message = 'تصویر قابل خواندن نیست: ' + e.toString());
    }
  }

  Future<void> _savePng() async {
    if (_cover == null || _busy) return;
    setState(() { _busy = true; _message = null; });
    try {
      await WidgetsBinding.instance.endOfFrame;
      final object = _previewKey.currentContext?.findRenderObject();
      if (object is! RenderRepaintBoundary) throw StateError('پیش‌نمایش آماده نیست.');
      final image = await object.toImage(pixelRatio: 3);
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) throw StateError('ساخت PNG ناموفق بود.');
        await FileSaver.instance.saveFile(
          name: _fileName + '_mockup',
          bytes: data.buffer.asUint8List(),
          fileExtension: 'png',
          mimeType: MimeType.png,
        );
      } finally { image.dispose(); }
      if (mounted) setState(() => _message = 'فایل PNG موکاپ ذخیره شد.');
    } catch (e) {
      if (mounted) setState(() => _message = 'ذخیره‌سازی ناموفق بود: ' + e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _heading(String value) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
  );

  Widget _field(String label, TextEditingController controller, String suffix, {void Function(String)? changed}) =>
    TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: changed,
      decoration: InputDecoration(labelText: label, suffixText: suffix, border: const OutlineInputBorder(), isDense: true),
    );

  Widget _preview() => RepaintBoundary(
    key: _previewKey,
    child: SizedBox(
      width: 720, height: 500,
      child: CustomPaint(
        painter: _BookMockupPainter(
          cover: _cover!, rtl: _rtl, scene: _scene,
          background: _backgroundColor, transparent: _background == 0,
          widthCm: _bookWidthCm, heightCm: _bookHeightCm,
          spineCm: _spineCm, pages: int.tryParse(_pagesController.text) ?? 200,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('کارگاه ساخت موکاپ جلد کتاب'), centerTitle: true),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: ListView(
              padding: const EdgeInsets.all(22),
              children: [
                Card(
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _heading('۱. انتخاب تصویر جلد'),
                      Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                        FilledButton.icon(
                          onPressed: _busy ? null : _pickCover,
                          icon: const Icon(Icons.image_outlined),
                          label: const Text('بارگذاری تصویر جلد'),
                        ),
                        Text(_cover == null ? 'هنوز تصویری انتخاب نشده است' : 'تصویر انتخاب شد: ' + _fileName, overflow: TextOverflow.ellipsis),
                      ]),
                      const Divider(height: 28),
                      _heading('۲. مشخصات واقعی کتاب'),
                      LayoutBuilder(builder: (context, c) {
                        final cut = DropdownButtonFormField<String>(
                          value: _cut, isExpanded: true,
                          decoration: const InputDecoration(labelText: 'قطع کتاب', border: OutlineInputBorder()),
                          items: _cuts.entries.map((e) => DropdownMenuItem(
                            value: e.key, child: Text(e.value.label + ' (' + e.value.width.toString() + ' × ' + e.value.height.toString() + ' cm)'),
                          )).toList(),
                          onChanged: (v) { if (v != null) setState(() => _cut = v); },
                        );
                        final spine = _field('ضخامت واقعی عطف', _spineController, 'cm', changed: (_) => setState(() {}));
                        final pages = _field('تعداد صفحات', _pagesController, 'صفحه');
                        if (c.maxWidth < 650) return Column(children: [cut, const SizedBox(height: 12), spine, const SizedBox(height: 12), pages]);
                        return Row(children: [
                          Expanded(child: cut), const SizedBox(width: 12),
                          Expanded(child: spine), const SizedBox(width: 12),
                          Expanded(child: pages),
                        ]);
                      }),
                      const SizedBox(height: 10),
                      Text('ابعاد: ' + _bookWidthCm.toStringAsFixed(1) + ' × ' + _bookHeightCm.toStringAsFixed(1) + ' سانتی‌متر  |  عطف: ' + _spineCm.toStringAsFixed(2) + ' سانتی‌متر'),
                      const SizedBox(height: 6),
                      const Text('ضخامت واردشده مستقیماً در عمق سه‌بعدی عطف استفاده می‌شود؛ تعداد صفحات جایگزین اندازه‌گیری عطف نیست.', style: TextStyle(fontSize: 12)),
                      const Divider(height: 28),
                      _heading('۳. چیدمان موکاپ'),
                      DropdownButtonFormField<int>(
                        value: _scene,
                        decoration: const InputDecoration(labelText: 'چیدمان', border: OutlineInputBorder()),
                        items: const [
                          DropdownMenuItem(value: 0, child: Text('یک کتاب ایستاده')),
                          DropdownMenuItem(value: 1, child: Text('سه کتاب افقی روی‌هم')),
                          DropdownMenuItem(value: 2, child: Text('ترکیبی؛ سه کتاب افقی و یک کتاب ایستاده')),
                        ],
                        onChanged: (v) { if (v != null) setState(() => _scene = v); },
                      ),
                      const Divider(height: 28),
                      _heading('۴. جهت صحافی'),
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: true, label: Text('راست‌صحافی'), icon: Icon(Icons.format_textdirection_r_to_l)),
                          ButtonSegment(value: false, label: Text('چپ‌صحافی'), icon: Icon(Icons.format_textdirection_l_to_r)),
                        ],
                        selected: <bool>{_rtl},
                        onSelectionChanged: (v) => setState(() => _rtl = v.first),
                      ),
                      const Divider(height: 28),
                      _heading('۵. پس‌زمینه خروجی'),
                      DropdownButtonFormField<int>(
                        value: _background,
                        decoration: const InputDecoration(border: OutlineInputBorder()),
                        items: const [
                          DropdownMenuItem(value: 0, child: Text('شفاف واقعی (PNG Alpha)')),
                          DropdownMenuItem(value: 1, child: Text('کرم استودیویی')),
                          DropdownMenuItem(value: 2, child: Text('سرمه‌ای تیره')),
                          DropdownMenuItem(value: 3, child: Text('سفید')),
                        ],
                        onChanged: (v) { if (v != null) setState(() => _background = v); },
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 18),
                Card(
                  elevation: 0,
                  color: colors.surfaceContainerHighest.withOpacity(0.55),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: [
                      _heading('۶. پیش‌نمایش سه‌بعدی'),
                      Center(
                        child: FittedBox(
                          fit: BoxFit.contain,
                          child: _cover == null
                            ? Container(
                                width: 720, height: 500, alignment: Alignment.center,
                                decoration: BoxDecoration(border: Border.all(color: colors.outlineVariant), borderRadius: BorderRadius.circular(14)),
                                child: const Column(mainAxisSize: MainAxisSize.min, children: [
                                  Icon(Icons.menu_book_outlined, size: 64),
                                  SizedBox(height: 10),
                                  Text('پس از بارگذاری جلد، مدل سه‌بعدی ساخته می‌شود'),
                                ]),
                              )
                            : _preview(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _cover == null || _busy ? null : _savePng,
                        icon: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save_alt),
                        label: Text(_busy ? 'در حال ساخت PNG...' : 'ذخیره خروجی PNG'),
                      ),
                      if (_message != null) ...[
                        const SizedBox(height: 12),
                        SelectableText(_message!, textAlign: TextAlign.center),
                      ],
                    ]),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text('جلد اصلی بدون افزودن نوشته یا عناصر تازه روی سطح کتاب قرار می‌گیرد. خروجی شفاف برای استفاده در اپلیکیشن آماده می‌شود.', textAlign: TextAlign.center),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BookMockupPainter extends CustomPainter {
  _BookMockupPainter({
    required this.cover, required this.rtl, required this.scene,
    required this.background, required this.transparent,
    required this.widthCm, required this.heightCm,
    required this.spineCm, required this.pages,
  });
  final ui.Image cover;
  final bool rtl;
  final int scene;
  final Color background;
  final bool transparent;
  final double widthCm, heightCm, spineCm;
  final int pages;

  @override
  void paint(Canvas canvas, Size size) {
    if (!transparent) {
      canvas.drawRect(Offset.zero & size, Paint()..shader = ui.Gradient.linear(
        Offset.zero, Offset(size.width, size.height),
        [background, Color.lerp(background, Colors.black, .10)!],
      ));
    }
    if (scene == 1 || scene == 2) _drawStack(canvas);
    if (scene == 0 || scene == 2) _drawStanding(canvas);
  }

  void _drawStack(Canvas canvas) {
    const h = 255.0;
    final w = h * widthCm / heightCm;
    final d = h * spineCm / heightCm;
    for (var i = 0; i < 3; i++) {
      canvas.save();
      canvas.translate(180 + i * 5.0, 390 - i * 55.0);
      canvas.rotate(-1.57079632679);
      _drawBook(canvas, w, h, d, i == 0);
      canvas.restore();
    }
  }

  void _drawStanding(Canvas canvas) {
    const h = 285.0;
    final w = h * widthCm / heightCm;
    final d = h * spineCm / heightCm;
    canvas.save();
    canvas.translate(490, 255);
    canvas.rotate(-0.025);
    _drawBook(canvas, w, h, d, true);
    canvas.restore();
  }

  void _drawBook(Canvas canvas, double w, double h, double depth, bool shadow) {
    final l = -w / 2, t = -h / 2, r = w / 2, b = h / 2;
    final front = [Offset(l, t), Offset(r, t), Offset(r, b), Offset(l, b)];
    final delta = Offset(rtl ? depth : -depth, -depth * .42);
    final rear = front.map((p) => p + delta).toList();

    if (shadow) {
      final shadowPath = Path()..addPolygon(rear, true);
      canvas.drawShadow(shadowPath, Colors.black.withOpacity(.34), 18, true);
    }
    _poly(canvas, rear, const Color(0xFF282522));
    _poly(canvas, [front[0], front[1], rear[1], rear[0]], const Color(0xFFF0E9DA));

    final edge = rtl ? 1 : 0;
    final edgeBottom = edge == 1 ? 2 : 3;
    final edgeA = front[edge], edgeB = front[edgeBottom];
    final rearA = rear[edge], rearB = rear[edgeBottom];
    _poly(canvas, [edgeA, rearA, rearB, edgeB], const Color(0xFFE8E0D0));
    final lines = Paint()..color = const Color(0xFFB8AD9B).withOpacity(.65)..strokeWidth = .65;
    for (var i = 1; i < 10; i++) {
      final f = i / 10;
      canvas.drawLine(Offset.lerp(edgeA, edgeB, f)!, Offset.lerp(rearA, rearB, f)!, lines);
    }

    final spineA = rtl ? 0 : 1;
    final spineB = rtl ? 3 : 2;
    final spinePaint = Paint()..shader = ui.Gradient.linear(
      front[spineA], rear[spineA],
      const [Color(0xFF17191D), Color(0xFF77716A), Color(0xFF292725)],
    );
    _poly(canvas, [front[spineA], rear[spineA], rear[spineB], front[spineB]], Colors.black, paint: spinePaint);

    final frontPath = Path()..addPolygon(front, true);
    canvas.save();
    canvas.clipPath(frontPath);
    canvas.drawPath(frontPath, Paint()..color = const Color(0xFF302B27));
    _texture(canvas, front, w, h);
    canvas.restore();
    canvas.drawPath(frontPath, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = Colors.black.withOpacity(.28));
  }

  void _texture(Canvas canvas, List<Offset> q, double w, double h) {
    final imageRatio = cover.width / cover.height;
    final faceRatio = w / h;
    var u0 = 0.0, u1 = 1.0, v0 = 0.0, v1 = 1.0;
    if (imageRatio > faceRatio) {
      final fit = faceRatio / imageRatio;
      v0 = (1 - fit) / 2; v1 = 1 - v0;
    } else {
      final fit = imageRatio / faceRatio;
      u0 = (1 - fit) / 2; u1 = 1 - u0;
    }
    final p0 = _point(q, u0, v0), p1 = _point(q, u1, v0);
    final p2 = _point(q, u1, v1), p3 = _point(q, u0, v1);
    final vertices = ui.Vertices(
      ui.VertexMode.triangles,
      [p0, p1, p2, p0, p2, p3],
      textureCoordinates: [
        const Offset(0, 0), Offset(cover.width.toDouble(), 0),
        Offset(cover.width.toDouble(), cover.height.toDouble()),
        const Offset(0, 0), Offset(cover.width.toDouble(), cover.height.toDouble()),
        Offset(0, cover.height.toDouble()),
      ],
    );
    final shader = ui.ImageShader(
      cover, ui.TileMode.clamp, ui.TileMode.clamp,
      Float64List.fromList([1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1]),
    );
    canvas.drawVertices(vertices, BlendMode.srcOver, Paint()..shader = shader);
    vertices.dispose();
  }

  Offset _point(List<Offset> q, double u, double v) {
    final top = Offset.lerp(q[0], q[1], u)!;
    final bottom = Offset.lerp(q[3], q[2], u)!;
    return Offset.lerp(top, bottom, v)!;
  }

  void _poly(Canvas canvas, List<Offset> points, Color color, {Paint? paint}) {
    canvas.drawPath(Path()..addPolygon(points, true), paint ?? (Paint()..color = color));
  }

  @override
  bool shouldRepaint(covariant _BookMockupPainter old) =>
      old.cover != cover || old.rtl != rtl || old.scene != scene ||
      old.background != background || old.transparent != transparent ||
      old.widthCm != widthCm || old.heightCm != heightCm ||
      old.spineCm != spineCm || old.pages != pages;
}
