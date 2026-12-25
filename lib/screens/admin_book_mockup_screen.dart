import 'dart:math' as math;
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
  final _spine = TextEditingController(text: '1.5');
  final _width = TextEditingController(text: '14.5');
  final _height = TextEditingController(text: '21.5');
  final _boardOverhang = TextEditingController(text: '0.25');
  final _boardThickness = TextEditingController(text: '0.20');
  bool _hardcover = false;
  ui.Image? _uprightCover, _uprightSpine, _stackCover, _stackSpine;
  bool get _layersReady => _uprightCover != null && _uprightSpine != null && _stackCover != null && _stackSpine != null;
  String _fileName = 'book_mockup';
  bool _rtl = true, _busy = false, _realistic = true;
  String _cut = 'roqei';
  int _background = 0;
  double _uprightYaw = -0.65, _uprightPitch = 0.34;
  double _stackYaw = -0.65, _stackPitch = 0.34;
  bool _adjustingUpright = true;
  double _cameraYaw = 0, _cameraPitch = 0, _cameraZoom = 1;
  double _lightIntensity = .72, _lightAngle = -0.65;
  String? _message;

  static const Map<String, ({String label, double width, double height})> _cuts = {
    'pocket': (label: 'جیبی', width: 11, height: 15),
    'paltoei': (label: 'پالتویی', width: 11.5, height: 21),
    'roqei': (label: 'رقعی', width: 14.5, height: 21.5),
    'vaziri': (label: 'وزیری', width: 16.8, height: 24),
    'custom': (label: 'سفارشی', width: 14.5, height: 21.5),
  };
  double get _w => _cut == 'custom'
      ? (double.tryParse(_width.text.trim().replaceAll(',', '.')) ?? 14.5).clamp(1, 60).toDouble()
      : _cuts[_cut]!.width;
  double get _h => _cut == 'custom'
      ? (double.tryParse(_height.text.trim().replaceAll(',', '.')) ?? 21.5).clamp(1, 90).toDouble()
      : _cuts[_cut]!.height;
  double get _boardOverhangValue => (double.tryParse(_boardOverhang.text.trim().replaceAll(',', '.')) ?? .25).clamp(0, 1).toDouble();
  double get _boardThicknessValue => (double.tryParse(_boardThickness.text.trim().replaceAll(',', '.')) ?? .20).clamp(.05, .6).toDouble();
  double get _d {
    final value = double.tryParse(_spine.text.trim().replaceAll(',', '.'));
    return value == null || !value.isFinite ? 1.5 : value.clamp(.1, 10).toDouble();
  }
  Color get _bg => switch (_background) {
    1 => const Color(0xFFE8E0D4), 2 => const Color(0xFF263445),
    3 => Colors.white, _ => Colors.transparent,
  };

  @override
  void dispose() { _spine.dispose(); _width.dispose(); _height.dispose(); _boardOverhang.dispose(); _boardThickness.dispose(); _uprightCover?.dispose(); _uprightSpine?.dispose(); _stackCover?.dispose(); _stackSpine?.dispose(); super.dispose(); }

  Future<void> _pickLayer(String layer) async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: const ['png','jpg','jpeg','webp'], withData: true);
    if (result == null || result.files.isEmpty) return;
    final bytes = result.files.single.bytes;
    if (bytes == null) { setState(() => _message = 'خواندن تصویر ناموفق بود.'); return; }
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) { frame.image.dispose(); return; }
      final old = switch (layer) { 'uprightCover' => _uprightCover, 'uprightSpine' => _uprightSpine, 'stackCover' => _stackCover, _ => _stackSpine };
      setState(() {
        switch (layer) {
          case 'uprightCover': _uprightCover = frame.image; break;
          case 'uprightSpine': _uprightSpine = frame.image; break;
          case 'stackCover': _stackCover = frame.image; break;
          default: _stackSpine = frame.image; break;
        }
        _fileName = result.files.single.name.replaceAll(RegExp(r'\.[^.]+        _message = null;
      });
      await WidgetsBinding.instance.endOfFrame;
      if (old != null) old.dispose();
    } catch (e) { if (mounted) setState(() => _message = 'تصویر قابل خواندن نیست: ' + e.toString()); }
  }

  Future<void> _savePng() async {
    if (!_layersReady || _busy) return;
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
          name: _fileName + '_3d_mockup', bytes: data.buffer.asUint8List(),
          fileExtension: 'png', mimeType: MimeType.png,
        );
      } finally { image.dispose(); }
      if (mounted) setState(() => _message = 'فایل PNG موکاپ ذخیره شد.');
    } catch (e) { if (mounted) setState(() => _message = 'ذخیره‌سازی ناموفق بود: ' + e.toString()); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Widget _preview() => RepaintBoundary(
    key: _previewKey,
    child: SizedBox(
      width: 720, height: 500,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanUpdate: (d) => setState(() {
          _cameraYaw = (_cameraYaw + d.delta.dx * .009).clamp(-math.pi, math.pi).toDouble();
          _cameraPitch = (_cameraPitch - d.delta.dy * .007).clamp(-1.0, 1.0).toDouble();
        }),
        child: CustomPaint(painter: FourLayerBookMockupPainter(
          uprightCover: _uprightCover!, uprightSpine: _uprightSpine!, stackTopCover: _stackCover!, stackSpine: _stackSpine!, rtl: _rtl,
          widthCm: _w, heightCm: _h, spineCm: _d, hardcover: _hardcover,
          boardOverhangCm: _hardcover ? _boardOverhangValue : 0, boardThicknessCm: _hardcover ? _boardThicknessValue : 0,
          cameraYaw: _cameraYaw, cameraPitch: _cameraPitch, cameraZoom: _cameraZoom,
          lightIntensity: _lightIntensity, lightAngle: _lightAngle,
          background: _bg, transparent: _background == 0, realistic: _realistic,
          uprightYaw: _uprightYaw, uprightPitch: _uprightPitch,
          stackYaw: _stackYaw, stackPitch: _stackPitch,
        )), 
      ),
    ),
  );

  Widget _cameraSlider(String label, double value, double min, double max, ValueChanged<double> changed) =>
    Row(children: [SizedBox(width: 145, child: Text(label, style: const TextStyle(fontSize: 12))),
      Expanded(child: Slider(value: value.clamp(min, max).toDouble(), min: min, max: max, onChanged: changed))]);

  Widget _field(String label, TextEditingController c, String suffix, {ValueChanged<String>? changed}) =>
    TextField(controller: c, keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: changed, decoration: InputDecoration(labelText: label, suffixText: suffix,
      border: const OutlineInputBorder(), isDense: true));

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('کارگاه ساخت موکاپ جلد کتاب'), centerTitle: true),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Center(child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: ListView(padding: const EdgeInsets.all(22), children: [
            Card(elevation: 0, child: Padding(padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('۱. بارگذاری چهار لایهٔ مستقل موکاپ', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Wrap(spacing: 10, runSpacing: 10, children: [
                  FilledButton.tonalIcon(onPressed: _busy ? null : () => _pickLayer('uprightCover'), icon: const Icon(Icons.image), label: Text(_uprightCover == null ? '۱. روی جلد ایستاده' : '✓ روی جلد ایستاده')),
                  FilledButton.tonalIcon(onPressed: _busy ? null : () => _pickLayer('uprightSpine'), icon: const Icon(Icons.view_sidebar), label: Text(_uprightSpine == null ? '۲. عطف جلد ایستاده' : '✓ عطف جلد ایستاده')),
                  FilledButton.tonalIcon(onPressed: _busy ? null : () => _pickLayer('stackCover'), icon: const Icon(Icons.layers), label: Text(_stackCover == null ? '۳. روی جلد خوابیده' : '✓ روی جلد خوابیده')),
                  FilledButton.tonalIcon(onPressed: _busy ? null : () => _pickLayer('stackSpine'), icon: const Icon(Icons.view_week), label: Text(_stackSpine == null ? '۴. عطف جلد خوابیده' : '✓ عطف جلد خوابیده')),
                ]),
                Text(_layersReady ? 'هر چهار لایه بارگذاری شده‌اند.' : 'برای نمایش مدل نهایی، هر چهار تصویر را جداگانه بارگذاری کنید.', style: const TextStyle(fontSize: 12)),
                const Divider(height: 28),
                const Text('۲. مشخصات واقعی کتاب', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                LayoutBuilder(builder: (context, c) {
                  final cut = DropdownButtonFormField<String>(
                    value: _cut, isExpanded: true,
                    decoration: const InputDecoration(labelText: 'قطع کتاب', border: OutlineInputBorder()),
                    items: _cuts.entries.map((e) => DropdownMenuItem(value: e.key,
                      child: Text(e.value.label + ' (' + e.value.width.toString() + ' × ' + e.value.height.toString() + ' cm)'))).toList(),
                    onChanged: (v) { if (v != null) setState(() {
                      _cut = v;
                      if (v != 'custom') {
                        _width.text = _cuts[v]!.width.toString();
                        _height.text = _cuts[v]!.height.toString();
                      }
                    }); },
                  );
                  final spine = _field('ضخامت واقعی عطف', _spine, 'cm', changed: (_) => setState(() {}));
                  if (c.maxWidth < 650) return Column(children: [cut, const SizedBox(height: 12), spine]);
                  return Row(children: [Expanded(child: cut), const SizedBox(width: 12), Expanded(child: spine)]);
                }),
                const SizedBox(height: 10),
                Text('ابعاد: ' + _w.toStringAsFixed(1) + ' × ' + _h.toStringAsFixed(1) + ' سانتی‌متر | عطف: ' + _d.toStringAsFixed(2) + ' سانتی‌متر'),
                const Text('ضخامت عطف مستقیماً در عمق هندسی کتاب اعمال می‌شود؛ تعداد صفحات جایگزین اندازه‌گیری عطف نیست.', style: TextStyle(fontSize: 12)),
                const SizedBox(height: 12),
                LayoutBuilder(builder: (context, c) {
                  final width = _field('عرض کتاب', _width, 'cm', changed: (_) => setState(() => _cut = 'custom'));
                  final height = _field('ارتفاع کتاب', _height, 'cm', changed: (_) => setState(() => _cut = 'custom'));
                  if (c.maxWidth < 650) return Column(children: [width, const SizedBox(height: 12), height]);
                  return Row(children: [Expanded(child: width), const SizedBox(width: 12), Expanded(child: height)]);
                }),
                const Divider(height: 28),
                const Text('۳. نوع جلد', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('شومیز'), icon: Icon(Icons.menu_book_outlined)),
                    ButtonSegment(value: true, label: Text('جلد سخت'), icon: Icon(Icons.book)),
                  ],
                  selected: <bool>{_hardcover},
                  onSelectionChanged: (v) => setState(() => _hardcover = v.first),
                ),
                if (_hardcover) ...[
                  const SizedBox(height: 10),
                  LayoutBuilder(builder: (context, c) {
                    final overhang = _field('لب‌گردانی جلد نسبت به صفحات', _boardOverhang, 'cm', changed: (_) => setState(() {}));
                    final board = _field('ضخامت تختهٔ جلد', _boardThickness, 'cm', changed: (_) => setState(() {}));
                    if (c.maxWidth < 650) return Column(children: [overhang, const SizedBox(height: 10), board]);
                    return Row(children: [Expanded(child: overhang), const SizedBox(width: 12), Expanded(child: board)]);
                  }),
                  const Text('در حالت جلد سخت، تختهٔ جلد کمی از بلوک صفحات بیرون می‌زند و لبهٔ ضخیم‌تری دارد.', style: TextStyle(fontSize: 12)),
                ] else
                  const Text('جلد شومیز انعطاف‌پذیر و هم‌سطح‌تر با بلوک صفحات نمایش داده می‌شود.', style: TextStyle(fontSize: 12)),
                const Divider(height: 28),
                const Text('۴. سبک موکاپ', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('واقع‌گرایانه'), icon: Icon(Icons.view_in_ar)),
                    ButtonSegment(value: false, label: Text('ساده و سبک'), icon: Icon(Icons.layers_outlined)),
                  ],
                  selected: <bool>{_realistic},
                  onSelectionChanged: (v) => setState(() => _realistic = v.first),
                ),
                const Divider(height: 28),
                const Text('۴. چیدمان موکاپ', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                const InputDecorator(
                  decoration: InputDecoration(border: OutlineInputBorder(), labelText: 'ترکیب ثابت کارگاه'),
                  child: Text('سه جلد خوابیده روی هم + یک جلد ایستاده (دقیقاً چهار جلد)'),
                ),
                const Divider(height: 28),
                const Text('۴. جهت صحافی', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('راست‌صحافی'), icon: Icon(Icons.format_textdirection_r_to_l)),
                    ButtonSegment(value: false, label: Text('چپ‌صحافی'), icon: Icon(Icons.format_textdirection_l_to_r)),
                  ],
                  selected: <bool>{_rtl},
                  onSelectionChanged: (v) => setState(() {
                     _rtl = v.first;
                     _uprightYaw = _rtl ? -.65 : .65;
                     _stackYaw = _rtl ? -.65 : .65;
                   }),
                ),
                const Divider(height: 28),
                const Text('۵. پس‌زمینه خروجی', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  value: _background, decoration: const InputDecoration(border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('شفاف واقعی (PNG Alpha)')),
                    DropdownMenuItem(value: 1, child: Text('کرم استودیویی')),
                    DropdownMenuItem(value: 2, child: Text('سرمه‌ای تیره')),
                    DropdownMenuItem(value: 3, child: Text('سفید')),
                  ],
                  onChanged: (v) { if (v != null) setState(() => _background = v); },
                ),
              ]),
            )),
            const SizedBox(height: 18),
            Card(elevation: 0, color: colors.surfaceContainerHighest.withOpacity(.55),
              child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
                const Text('۶. پیش‌نمایش سه‌بعدی قابل چرخش', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text('برای چرخاندن کتاب، نشانگر را روی تصویر بکشید.', style: TextStyle(fontSize: 12)),
                const SizedBox(height: 10),
                Center(child: FittedBox(fit: BoxFit.contain, child: !_layersReady
                  ? Container(width: 720, height: 500, alignment: Alignment.center,
                    decoration: BoxDecoration(border: Border.all(color: colors.outlineVariant), borderRadius: BorderRadius.circular(14)),
                    child: const Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.view_in_ar_outlined, size: 64), SizedBox(height: 10),
                      Text('پس از بارگذاری جلد، مدل سه‌بعدی قابل چرخش ساخته می‌شود'),
                    ]))
                  : _preview())),
                const Align(alignment: Alignment.centerRight,
                  child: Text('تنظیم دوربین مجازی', style: TextStyle(fontWeight: FontWeight.bold))),
                const Text('با کشیدن تصویر یا لغزنده‌ها، دوربین را آزادانه در اطراف کتاب حرکت دهید.', style: TextStyle(fontSize: 12)),
                _cameraSlider('چرخش افقی دوربین', _cameraYaw, -math.pi, math.pi,
                  (v) => setState(() => _cameraYaw = v)),
                _cameraSlider('زاویه عمودی دوربین', _cameraPitch, -1.0, 1.0,
                  (v) => setState(() => _cameraPitch = v)),
                _cameraSlider('فاصله / بزرگ‌نمایی', _cameraZoom, .65, 1.65,
                  (v) => setState(() => _cameraZoom = v)),
                const Divider(height: 22),
                const Align(alignment: Alignment.centerRight,
                  child: Text('نورپردازی استودیویی', style: TextStyle(fontWeight: FontWeight.bold))),
                _cameraSlider('شدت نور', _lightIntensity, .25, 1.0,
                  (v) => setState(() => _lightIntensity = v)),
                _cameraSlider('جهت نور', _lightAngle, -math.pi, math.pi,
                  (v) => setState(() => _lightAngle = v)),
                Align(alignment: Alignment.centerLeft, child: TextButton.icon(
                  onPressed: () => setState(() { _cameraYaw = 0; _cameraPitch = 0; _cameraZoom = 1; _lightIntensity = .72; _lightAngle = -.65; }),
                  icon: const Icon(Icons.restart_alt), label: const Text('بازنشانی دوربین و نور'))),
                const Divider(height: 22),
                const Align(alignment: Alignment.centerRight,
                  child: Text('تنظیم مستقل زاویه اجزای کتاب', style: TextStyle(fontWeight: FontWeight.bold))),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('کتاب ایستاده'), icon: Icon(Icons.book)),
                    ButtonSegment(value: false, label: Text('سه جلد خوابیده'), icon: Icon(Icons.layers)),
                  ],
                  selected: <bool>{_adjustingUpright},
                  onSelectionChanged: (v) => setState(() => _adjustingUpright = v.first),
                ),
                Row(children: [
                  const Text('چرخش افقی'),
                  Expanded(child: Slider(
                    value: (_adjustingUpright ? _uprightYaw : _stackYaw).clamp(-1.2, 1.2).toDouble(),
                    min: -1.2, max: 1.2,
                    onChanged: (v) => setState(() {
                      if (_adjustingUpright) { _uprightYaw = v; } else { _stackYaw = v; }
                    })),
                  ),
                ]),
                Row(children: [
                  const Text('زاویه عمودی'),
                  Expanded(child: Slider(
                    value: _adjustingUpright ? _uprightPitch : _stackPitch,
                    min: -.85, max: .85,
                    onChanged: (v) => setState(() {
                      if (_adjustingUpright) { _uprightPitch = v; } else { _stackPitch = v; }
                    })),
                  ),
                  IconButton(tooltip: 'بازنشانی زاویه همین بخش', onPressed: () => setState(() {
                    if (_adjustingUpright) {
                      _uprightYaw = _rtl ? -.65 : .65; _uprightPitch = .34;
                    } else {
                      _stackYaw = _rtl ? -.65 : .65; _stackPitch = .34;
                    }
                  }), icon: const Icon(Icons.center_focus_strong)),
                ]),
                FilledButton.icon(
                  onPressed: !_layersReady || _busy ? null : _savePng,
                  icon: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save_alt),
                  label: Text(_busy ? 'در حال ساخت PNG...' : 'ذخیره خروجی PNG'),
                ),
                if (_message != null) ...[const SizedBox(height: 12), SelectableText(_message!, textAlign: TextAlign.center)],
              ]))),
            const Padding(padding: EdgeInsets.only(top: 12), child: Text(
              'مدل با مختصات سه‌بعدی، دوربین پرسپکتیو و سطوح مستقل جلد، عطف، پشت جلد و صفحات رندر می‌شود. تصویر جلد بدون کشیدگی یا برش روی سطح جلو نگاشت می‌شود.',
              textAlign: TextAlign.center)),
          ]),
        )),
      ),
    );
  }
}

class _V3 {
  const _V3(this.x, this.y, this.z);
  final double x, y, z;
  _V3 operator +(_V3 b) => _V3(x + b.x, y + b.y, z + b.z);
}
class _P3 {
  const _P3(this.point, this.depth);
  final Offset point;
  final double depth;
}
class _Face3 {
  const _Face3(
    this.vertices,
    this.color, {
    this.texture = false,
    this.textureImage,
    this.textureSource,
    this.textureScaleX = 1.0,
    this.textureScaleY = 1.0,
    this.stroke = true,
  });
  final List<_V3> vertices;
  final Color color;
  final bool texture;
  final bool stroke;
  final ui.Image? textureImage;
  final Rect? textureSource;
  final double textureScaleX, textureScaleY;
}
class _Book3 {
  const _Book3(
    this.position, this.flat, this.width, this.height, this.depth, {
    this.localYaw = 0,
    this.upperStack = false,
  });
  final _V3 position;
  final bool flat;
  final double width, height, depth;
  // A small per-book yaw gives each volume its own natural, staggered pose.
  final double localYaw;
  final bool upperStack;
}

class _Book3DPainter extends CustomPainter {
  const _Book3DPainter({
    required this.cover, required this.coverBackground, required this.rtl, required this.scene,
    required this.background, required this.transparent, required this.realistic,
    required this.hardcover, required this.boardOverhangCm, required this.boardThicknessCm,
    required this.widthCm, required this.heightCm, required this.spineCm,
    required this.uprightYaw, required this.uprightPitch,
    required this.stackYaw, required this.stackPitch,
    this.cameraYaw = 0, this.cameraPitch = 0, this.cameraZoom = 1,
    this.lightIntensity = .72, this.lightAngle = -.65,
    this.uprightCover,
    this.uprightSpine,
    this.stackTopCover,
    this.stackSpine,
    this.uprightCoverScaleX = 1.0, this.uprightCoverScaleY = 1.0,
    this.uprightSpineScaleX = 1.0, this.uprightSpineScaleY = 1.0,
    this.stackTopCoverScaleX = 1.0, this.stackTopCoverScaleY = 1.0,
    this.stackSpineScaleX = 1.0, this.stackSpineScaleY = 1.0,
  });
  final ui.Image? cover;
  final ui.Image? uprightCover, uprightSpine;
  final ui.Image? stackTopCover, stackSpine;
  final double uprightCoverScaleX, uprightCoverScaleY, uprightSpineScaleX, uprightSpineScaleY;
  final double stackTopCoverScaleX, stackTopCoverScaleY;
  final double stackSpineScaleX, stackSpineScaleY;
  final Color coverBackground;
  final bool rtl, transparent, realistic, hardcover;
  final double boardOverhangCm, boardThicknessCm;
  final int scene;
  final Color background;
  final double widthCm, heightCm, spineCm;
  final double uprightYaw, uprightPitch, stackYaw, stackPitch;
  final double cameraYaw, cameraPitch, cameraZoom, lightIntensity, lightAngle;
  static const double _focal = 1200, _camera = 900;

  @override
  void paint(Canvas canvas, Size size) {
    if (!transparent) {
      canvas.drawRect(Offset.zero & size, Paint()..shader = ui.Gradient.linear(
        Offset(size.width * (.5 + .45 * math.cos(lightAngle)), size.height * (.5 + .45 * math.sin(lightAngle))),
        Offset(size.width * (.5 - .45 * math.cos(lightAngle)), size.height * (.5 - .45 * math.sin(lightAngle))),
        [Color.lerp(background, Colors.white, lightIntensity * .10)!, Color.lerp(background, Colors.black, (1 - lightIntensity) * .18)!]));
    }
    final renderFaces = <({List<_P3> points, _Face3 face})>[];
    final books = _books();

    // A soft contact shadow beneath the complete stack. It is painted on
    // the transparent canvas, so the exported PNG keeps real alpha outside
    // the books and their natural shadow.
    if (((scene == 2 && books.length == 3) || (scene == 3 && books.length == 4)) && realistic) {
      final bottomY = books.first.position.y - books.first.depth / 2 - .7;
      final shadowBook = _Book3(
        _V3(0, bottomY, 0), true, books.first.width + 14,
        books.first.height + 18, .5,
      );
      final shadowVertices = [
        _V3(-shadowBook.width / 2, -shadowBook.height / 2, 0),
        _V3(shadowBook.width / 2, -shadowBook.height / 2, 0),
        _V3(shadowBook.width / 2, shadowBook.height / 2, 0),
        _V3(-shadowBook.width / 2, shadowBook.height / 2, 0),
      ];
      final shadowPath = Path()
        ..addPolygon(shadowVertices.map((v) =>
          _project(_cameraPoint(_world(v, shadowBook), shadowBook)).point).toList(), true);
      canvas.drawShadow(shadowPath, const Color(0x99000000), 15, true);
    }

    for (final book in books) {
      for (final face in _faces(book)) {
        final points = face.vertices.map((v) => _project(_cameraPoint(_world(v, book), book))).toList();
        if (points.every((p) => p.depth >= _camera - 2)) continue;
        renderFaces.add((points: points, face: face));
      }
    }
    renderFaces.sort((a, b) => _averageDepth(a.points).compareTo(_averageDepth(b.points)));
    for (final item in renderFaces) {
      final points = item.points.map((p) => p.point).toList();
      final path = Path()..addPolygon(points, true);
      final center = points.fold<Offset>(Offset.zero, (sum, p) => sum + p) / points.length.toDouble();
      final lightProjection = (center.dx - size.width / 2) * math.cos(lightAngle) +
          (size.height / 2 - center.dy) * math.sin(lightAngle);
      final lightFactor = (0.78 + lightIntensity * 0.22 *
          (lightProjection / math.max(size.width, size.height)).clamp(-0.5, 0.5)).clamp(0.62, 1.0).toDouble();
      if (item.face.texture) {
        _drawTexture(
          canvas,
          points,
          image: item.face.textureImage,
          sourceRect: item.face.textureSource,
          scaleX: item.face.textureScaleX,
          scaleY: item.face.textureScaleY,
          lightFactor: lightFactor,
          drawOutline: item.face.stroke,
        );
      } else {
        final paint = Paint()..color = Color.lerp(Colors.black, item.face.color, lightFactor)!;
        if (realistic && item.face.color == const Color(0xFF37312D)) {
          paint.shader = ui.Gradient.linear(points.first, points.last,
            const [Color(0xFF17191D), Color(0xFF756B60), Color(0xFF252321)]);
        }
        canvas.drawPath(path, paint);
        if (item.face.stroke) {
          canvas.drawPath(path, Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .7
            ..color = Colors.black.withOpacity(.18));
        }
      }
    }
    _pageLines(canvas, books);
  }

  double _averageDepth(List<_P3> p) => p.fold<double>(0, (s, v) => s + v.depth) / p.length;

  List<_Book3> _books() {
    final w = widthCm * 10, h = heightCm * 10, d = spineCm * 10;
    if (scene == 0) return [_Book3(const _V3(0, -8, 0), false, w, h, d)];
    // Shared dimensions and offsets for the built-in geometric mockup renderer.
    // No external PSD or template file is required.
    // Keep stacked volumes in contact; a deliberate gap reads as an
    // unwanted extra layer in the preview and exposes the spine ends.
    const stackGap = 0.0;
    final offsets = <(double x, double z, double yaw)>[
      (-w * .045, h * .035, -.045), // bottom book
      ( w * .045, -h * .025, .045), // top book
    ];

    if (scene == 1) {
      return [
        for (var i = 0; i < 2; i++)
          _Book3(
            _V3(offsets[i].$1, -42 + i * (d + stackGap), offsets[i].$2),
            true, w, h, d, localYaw: offsets[i].$3, upperStack: i == 1,
          ),
      ];
    }

    if (scene == 3) {
      // Three horizontal volumes form the base, with one upright book
      // standing on the top volume: exactly four books in the preview.
      final topStackY = (d + stackGap) + d / 2;
      final uprightCenterY = topStackY + h / 2;
      final uprightOffset = offsets[1];
      return [
        for (var i = 0; i < 3; i++)
          _Book3(
            _V3(
              (i - 1) * w * .035,
              (i - 1) * (d + stackGap),
              (1 - i) * h * .018,
            ),
            true, w, h, d,
            localYaw: (i - 1) * .035,
            upperStack: i == 2,
          ),
        _Book3(
          _V3(uprightOffset.$1, uprightCenterY, uprightOffset.$2),
          false, w, h, d,
        ),
      ];
    }

    // The second horizontal volume is the support plane for the upright book.
    final stackTop = .5 * d + stackGap;
    final uprightCenterY = stackTop + h / 2;
    final topOffset = offsets[1];

    return [
      for (var i = 0; i < 2; i++)
        _Book3(
          _V3(offsets[i].$1, (i - .5) * (d + stackGap), offsets[i].$2),
          true, w, h, d, localYaw: offsets[i].$3, upperStack: i == 1,
        ),
      _Book3(
        _V3(topOffset.$1, uprightCenterY, topOffset.$2),
        false, w, h, d,
      ),
    ];
  }

  List<_Face3> _faces(_Book3 b) {
    final coverW = b.width + (hardcover ? boardOverhangCm * 20 : 0);
    final coverH = b.height + (hardcover ? boardOverhangCm * 20 : 0);
    final coverD = b.depth + (hardcover ? boardThicknessCm * 20 : 0);
    final x = coverW / 2, y = coverH / 2, z = coverD / 2;
    final pageX = b.width / 2, pageY = b.height / 2, pageZ = b.depth / 2;
    final front = [_V3(-x,-y,z), _V3(x,-y,z), _V3(x,y,z), _V3(-x,y,z)];
    final back = [_V3(x,-y,-z), _V3(-x,-y,-z), _V3(-x,y,-z), _V3(x,y,-z)];
    // The page block keeps its measured size; only the hard-cover boards
    // overhang it, so the object reads as a bound book rather than a larger box.
    final left = [_V3(-pageX,-pageY,pageZ), _V3(-pageX,-pageY,-pageZ), _V3(-pageX,pageY,-pageZ), _V3(-pageX,pageY,pageZ)];
    final right = [_V3(pageX,-pageY,-pageZ), _V3(pageX,-pageY,pageZ), _V3(pageX,pageY,pageZ), _V3(pageX,pageY,-pageZ)];
    final top = [_V3(-x,y,z), _V3(x,y,z), _V3(x,y,-z), _V3(-x,y,-z)];
    final bottom = [_V3(-x,-y,-z), _V3(x,-y,-z), _V3(x,-y,z), _V3(-x,-y,z)];
    return [
      _Face3(
        front,
        const Color(0xFF302B27),
        // One horizontal-cover input is shared by both horizontal books.
        // No separate fifth artwork surface or image input is rendered.
        texture: true,
        textureImage: b.flat ? stackTopCover : uprightCover,
        textureScaleX: b.flat ? stackTopCoverScaleX : uprightCoverScaleX,
        textureScaleY: b.flat ? stackTopCoverScaleY : uprightCoverScaleY,
      ),
      _Face3(back, const Color(0xFF39332F)),
      // All books use the same straight, full-length spine geometry.
      // The former segmented bowed spine made the lower horizontal volume
      // appear semicircular and could leave an uncovered strip at its end.
      _flatSpineFace(
        b,
        rtl ? 1.0 : -1.0,
        coverW,
        coverH,
        coverD,
        textureImage: b.flat ? stackSpine : uprightSpine,
        textureScaleY: b.flat ? stackSpineScaleY : uprightSpineScaleY,
      ),
      _Face3(rtl ? left : right, const Color(0xFFE9E1D2)),
      _Face3(top, const Color(0xFFF0E9DA)),
      _Face3(bottom, const Color(0xFFD8CFBF)),
    ];
  }

  _Face3 _flatSpineFace(
    _Book3 book,
    double side,
    double coverWidth,
    double coverHeight,
    double coverDepth, {
    ui.Image? textureImage,
    double textureScaleY = 1.0,
  }) {
    // The spine must meet the outer cover edge, including any hardcover
    // overhang. Using the inner page-block width leaves a visible end gap.
    final x = side * coverWidth / 2;
    final halfHeight = coverHeight / 2;
    final halfDepth = coverDepth / 2;
    return _Face3(
      [
        _V3(x, -halfHeight, -halfDepth),
        _V3(x, -halfHeight, halfDepth),
        _V3(x, halfHeight, halfDepth),
        _V3(x, halfHeight, -halfDepth),
      ],
      const Color(0xFF37312D),
      texture: textureImage != null,
      textureImage: textureImage,
      textureScaleX: 1.0,
      textureScaleY: textureScaleY,
      stroke: false,
    );
  }

  List<_Face3> _roundedSpineFaces(
    _Book3 book,
    double side,
    double coverHeight,
    double coverDepth, {
    ui.Image? textureImage,
    double textureScaleX = 1.0,
    double textureScaleY = 1.0,
  }) {
    const segments = 12;
    final halfWidth = book.width / 2;
    final halfHeight = coverHeight / 2;
    final halfDepth = coverDepth / 2;
    // The spine bows outward most at its centre and blends into both covers.
    // Keep the radius proportional to the real book thickness, with a small
    // minimum so thin books do not look like sharp cardboard boxes.
    final radius = math.max(1.2, math.min(coverDepth * .30, 7.0)).toDouble();
    final faces = <_Face3>[];

    _V3 point(double t, double y) {
      final bow = radius * math.sin(math.pi * t);
      final x = side * (halfWidth + bow);
      final z = halfDepth - coverDepth * t;
      return _V3(x, y, z);
    }

    final horizontalScale = textureScaleX.clamp(0.1, 2.0).toDouble();
    final activeStart = (1 - horizontalScale) / 2;
    final activeEnd = activeStart + horizontalScale;
    for (var i = 0; i < segments; i++) {
      final t0 = i / segments;
      final t1 = (i + 1) / segments;
      final mid = (t0 + t1) / 2;
      // Use the sampled printed-cover background as the spine's base hue.
      // Graduated lighting preserves the rounded form and clearly shows the
      // measurable spine width without introducing an unrelated fixed colour.
      final light = .72 + .22 * math.sin(math.pi * mid);
      final base = Color.lerp(
        Color.lerp(coverBackground, Colors.black, .16)!,
        Color.lerp(coverBackground, Colors.white, .18)!,
        light.clamp(0.0, 1.0).toDouble(),
      )!;
      final overlapStart = math.max(t0, activeStart).toDouble();
      final overlapEnd = math.min(t1, activeEnd).toDouble();
      void addBaseFace(double from, double to) {
        if (to <= from) return;
        faces.add(_Face3([
          point(to, -halfHeight),
          point(from, -halfHeight),
          point(from, halfHeight),
          point(to, halfHeight),
        ], base, stroke: false));
      }

      if (textureImage == null || overlapEnd <= overlapStart) {
        addBaseFace(t0, t1);
        continue;
      }
      // Fill only the parts outside the artwork with the sampled spine hue.
      // No overlapping base/texture polygons means painter depth sorting
      // cannot accidentally cover the uploaded artwork.
      addBaseFace(t0, overlapStart);
      addBaseFace(overlapEnd, t1);

      // Scale the artwork across the whole curved spine, not separately
      // inside each tiny segment. This keeps the printed image continuous.
      final sourceLeft = textureImage.width *
          (1 - (overlapEnd - activeStart) / horizontalScale);
      final sourceRight = textureImage.width *
          (1 - (overlapStart - activeStart) / horizontalScale);
      faces.add(_Face3([
        point(overlapEnd, -halfHeight),
        point(overlapStart, -halfHeight),
        point(overlapStart, halfHeight),
        point(overlapEnd, halfHeight),
      ], base,
        stroke: false,
        texture: true,
        textureImage: textureImage,
        textureScaleY: textureScaleY,
        textureSource: Rect.fromLTWH(
          sourceLeft,
          0,
          sourceRight - sourceLeft,
          textureImage.height.toDouble(),
        ),
      ));
    }
    return faces;
  }

  _V3 _world(_V3 v, _Book3 b) {
    var p = v;
    if (b.flat) {
      const a = -math.pi / 2;
      final c = math.cos(a), s = math.sin(a);
      p = _V3(p.x, p.y * c - p.z * s, p.y * s + p.z * c);
    }
    // Rotate each lying volume slightly around its own vertical axis before
    // applying the camera. This creates a natural staggered stack while
    // preserving independent camera controls for the upright book.
    if (b.localYaw != 0) {
      final c = math.cos(b.localYaw), s = math.sin(b.localYaw);
      p = _V3(p.x * c + p.z * s, p.y, -p.x * s + p.z * c);
    }
    return p + b.position;
  }

  _V3 _cameraPoint(_V3 p, _Book3 book) {
    // Rotate each book around its own centre, not around the scene origin.
    // This keeps the upright book's placement fixed while adjusting the
    // horizontal stack, and prevents either adjustment from shifting the
    // other part of the three-book composition.
    final yaw = book.flat ? stackYaw : uprightYaw;
    final pitch = book.flat ? stackPitch : uprightPitch;
    final local = _V3(p.x - book.position.x, p.y - book.position.y, p.z - book.position.z);
    final cy = math.cos(yaw), sy = math.sin(yaw);
    final x = local.x * cy + local.z * sy;
    final z = -local.x * sy + local.z * cy;
    final cp = math.cos(pitch), sp = math.sin(pitch);
    final rotated = _V3(
      x,
      local.y * cp - z * sp,
      local.y * sp + z * cp,
    );
    final objectPoint = rotated + book.position;
    final cyCamera = math.cos(cameraYaw), syCamera = math.sin(cameraYaw);
    final cameraX = objectPoint.x * cyCamera + objectPoint.z * syCamera;
    final cameraZ = -objectPoint.x * syCamera + objectPoint.z * cyCamera;
    final cpCamera = math.cos(cameraPitch), spCamera = math.sin(cameraPitch);
    return _V3(cameraX, objectPoint.y * cpCamera - cameraZ * spCamera,
      objectPoint.y * spCamera + cameraZ * cpCamera);
  }

  _P3 _project(_V3 p) {
    final divisor = math.max(120.0, _camera / cameraZoom - p.z);
    final scale = _focal / divisor;
    final targetY = (scene == 2 || scene == 3) ? 355.0 : 258.0;
    return _P3(Offset(360 + p.x * scale, targetY - p.y * scale), p.z);
  }

  void _drawTexture(
    Canvas canvas,
    List<Offset> q, {
    ui.Image? image,
    Rect? sourceRect,
    double scaleX = 1.0,
    double scaleY = 1.0,
    double lightFactor = 1.0,
    bool drawOutline = true,
  }) {
    final texture = image ?? cover;
    if (texture == null) {
      canvas.drawPath(
        Path()..addPolygon(q, true),
        Paint()..color = const Color(0xFF302B27),
      );
      return;
    }
    final faceW = _len(q[0], q[1]);
    final faceH = math.max(1.0, _len(q[0], q[3]));
    final imageRatio = texture.width / texture.height;
    final faceRatio = faceW / faceH;
    var l = 0.0, r = 1.0, t = 0.0, b = 1.0;
    if (sourceRect == null) {
      if (imageRatio > faceRatio) {
        final fit = faceRatio / imageRatio;
        t = (1 - fit) / 2;
        b = 1 - t;
      } else {
        final fit = imageRatio / faceRatio;
        l = (1 - fit) / 2;
        r = 1 - l;
      }
    }
    Offset point(double u, double v) {
      final top = Offset.lerp(q[3], q[2], u)!;
      final bottom = Offset.lerp(q[0], q[1], u)!;
      return Offset.lerp(top, bottom, v)!;
    }
    final insetX = (1 - scaleX.clamp(0.1, 2.0)) / 2;
    final insetY = (1 - scaleY.clamp(0.1, 2.0)) / 2;
    final u0 = l + (r - l) * insetX, u1 = r - (r - l) * insetX;
    final v0 = t + (b - t) * insetY, v1 = b - (b - t) * insetY;
    final p0 = point(u0, v0), p1 = point(u1, v0);
    final p2 = point(u1, v1), p3 = point(u0, v1);
    final clip = Path()..addPolygon(q, true);
    canvas.drawPath(clip, Paint()..color = const Color(0xFF292522));
    final src = sourceRect ??
        Rect.fromLTWH(0, 0, texture.width.toDouble(), texture.height.toDouble());
    final vertices = ui.Vertices(
      ui.VertexMode.triangles,
      [p0, p1, p2, p0, p2, p3],
      textureCoordinates: [
        Offset(src.left, src.top),
        Offset(src.right, src.top),
        Offset(src.right, src.bottom),
        Offset(src.left, src.top),
        Offset(src.right, src.bottom),
        Offset(src.left, src.bottom),
      ],
    );
    final shader = ui.ImageShader(
      texture,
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
    canvas.drawVertices(
      vertices,
      ui.BlendMode.srcOver,
      Paint()..shader = shader
        ..colorFilter = ColorFilter.mode(
          Color.fromARGB(255, (255 * lightFactor).round(), (255 * lightFactor).round(), (255 * lightFactor).round()),
          BlendMode.modulate,
        )
        ..filterQuality = FilterQuality.high,
    );
    canvas.restore();
    if (realistic && drawOutline) {
      canvas.drawPath(
        clip,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = Colors.black.withOpacity(.28),
      );
    }
  }

  double _len(Offset a, Offset b) => math.sqrt(math.pow(a.dx-b.dx,2) + math.pow(a.dy-b.dy,2));

  void _pageLines(Canvas canvas, List<_Book3> books) {
    final paint = Paint()..color = const Color(0xFFB8AD9B).withOpacity(.48)..strokeWidth = .65;
    for (final book in books) {
      final x = rtl ? -book.width / 2 : book.width / 2;
      for (var i = 1; i < 16; i++) {
        final y = -book.height / 2 + book.height * i / 16;
        final a = _project(_cameraPoint(_world(_V3(x,y,-book.depth/2), book), book));
        final b = _project(_cameraPoint(_world(_V3(x,y,book.depth/2), book), book));
        canvas.drawLine(a.point, b.point, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Book3DPainter old) =>
    old.cover != cover ||
    old.coverBackground != coverBackground ||
    old.uprightCover != uprightCover ||
    old.uprightSpine != uprightSpine ||
    old.stackTopCover != stackTopCover ||
    old.stackSpine != stackSpine ||
    old.uprightCoverScaleX != uprightCoverScaleX ||
    old.uprightCoverScaleY != uprightCoverScaleY ||
    old.uprightSpineScaleX != uprightSpineScaleX ||
    old.uprightSpineScaleY != uprightSpineScaleY ||
    old.stackTopCoverScaleX != stackTopCoverScaleX ||
    old.stackTopCoverScaleY != stackTopCoverScaleY ||
    old.stackSpineScaleX != stackSpineScaleX ||
    old.stackSpineScaleY != stackSpineScaleY ||
    old.rtl != rtl || old.scene != scene ||
    old.background != background || old.transparent != transparent ||
    old.realistic != realistic || old.hardcover != hardcover ||
    old.boardOverhangCm != boardOverhangCm ||
    old.boardThicknessCm != boardThicknessCm ||
    old.widthCm != widthCm || old.heightCm != heightCm ||
    old.spineCm != spineCm || old.uprightYaw != uprightYaw ||
    old.uprightPitch != uprightPitch || old.stackYaw != stackYaw ||
    old.stackPitch != stackPitch || old.cameraYaw != cameraYaw ||
    old.cameraPitch != cameraPitch || old.cameraZoom != cameraZoom ||
    old.lightIntensity != lightIntensity || old.lightAngle != lightAngle;
}

/// Four independently supplied artwork inputs: upright cover and spine,
/// plus shared horizontal cover and spine artwork.
class FourLayerBookMockupPainter extends CustomPainter {
  FourLayerBookMockupPainter({
    required this.uprightCover,
    required this.uprightSpine,
    required this.stackTopCover,
    required this.stackSpine,
    required this.rtl,
    this.uprightCoverScaleX = 1.0,
    this.uprightCoverScaleY = 1.0,
    this.uprightSpineScaleX = 1.0,
    this.uprightSpineScaleY = 1.0,
    this.stackTopCoverScaleX = 1.0,
    this.stackTopCoverScaleY = 1.0,
    this.stackSpineScaleX = 1.0,
    this.stackSpineScaleY = 1.0,
    this.widthCm = 14.5,
    this.heightCm = 21.5,
    this.spineCm = 1.5,
    this.hardcover = false,
    this.boardOverhangCm = 0.35,
    this.boardThicknessCm = 0.30,
    this.cameraYaw = 0, this.cameraPitch = 0, this.cameraZoom = 1,
    this.lightIntensity = .72, this.lightAngle = -.65,
    this.background = Colors.transparent, this.transparent = true, this.realistic = true,
    this.uprightYaw = .65, this.uprightPitch = .34,
    this.stackYaw = .65, this.stackPitch = .34,
  }) : _delegate = _Book3DPainter(
          cover: null,
          coverBackground: const Color(0xFF5B5148),
          rtl: rtl,
          scene: 3,
          background: background,
          transparent: transparent,
          realistic: realistic,
          hardcover: hardcover,
          boardOverhangCm: boardOverhangCm,
          boardThicknessCm: boardThicknessCm,
          cameraYaw: cameraYaw, cameraPitch: cameraPitch, cameraZoom: cameraZoom,
          lightIntensity: lightIntensity, lightAngle: lightAngle,
          widthCm: widthCm,
          heightCm: heightCm,
          spineCm: spineCm,
          uprightYaw: uprightYaw,
          uprightPitch: uprightPitch,
          stackYaw: stackYaw,
          stackPitch: stackPitch,
          uprightCover: uprightCover,
          uprightSpine: uprightSpine,
          stackTopCover: stackTopCover,
          stackSpine: stackSpine,
          uprightCoverScaleX: uprightCoverScaleX,
          uprightCoverScaleY: uprightCoverScaleY,
          uprightSpineScaleX: uprightSpineScaleX,
          uprightSpineScaleY: uprightSpineScaleY,
          stackTopCoverScaleX: stackTopCoverScaleX,
          stackTopCoverScaleY: stackTopCoverScaleY,
          stackSpineScaleX: stackSpineScaleX,
          stackSpineScaleY: stackSpineScaleY,
        );

  final ui.Image? uprightCover, uprightSpine;
  final ui.Image? stackTopCover, stackSpine;
  final double uprightCoverScaleX, uprightCoverScaleY;
  final double uprightSpineScaleX, uprightSpineScaleY;
  final double stackTopCoverScaleX, stackTopCoverScaleY;
  final double stackSpineScaleX, stackSpineScaleY;
  final double widthCm, heightCm, spineCm;
  final double boardOverhangCm, boardThicknessCm;
  final double cameraYaw, cameraPitch, cameraZoom, lightIntensity, lightAngle;
  final Color background;
  final bool transparent, realistic;
  final double uprightYaw, uprightPitch, stackYaw, stackPitch;
  final bool rtl, hardcover;
  final _Book3DPainter _delegate;

  @override
  void paint(Canvas canvas, Size size) => _delegate.paint(canvas, size);

  @override
  bool shouldRepaint(covariant FourLayerBookMockupPainter old) =>
      old.uprightCover != uprightCover ||
      old.uprightSpine != uprightSpine ||
      old.stackTopCover != stackTopCover ||
      old.stackSpine != stackSpine ||
      old.uprightCoverScaleX != uprightCoverScaleX ||
      old.uprightCoverScaleY != uprightCoverScaleY ||
      old.uprightSpineScaleX != uprightSpineScaleX ||
      old.uprightSpineScaleY != uprightSpineScaleY ||
      old.stackTopCoverScaleX != stackTopCoverScaleX ||
      old.stackTopCoverScaleY != stackTopCoverScaleY ||
      old.stackSpineScaleX != stackSpineScaleX ||
      old.stackSpineScaleY != stackSpineScaleY ||
      old.widthCm != widthCm ||
      old.heightCm != heightCm ||
      old.spineCm != spineCm ||
      old.boardOverhangCm != boardOverhangCm ||
      old.boardThicknessCm != boardThicknessCm ||
      old.cameraYaw != cameraYaw || old.cameraPitch != cameraPitch || old.cameraZoom != cameraZoom ||
      old.lightIntensity != lightIntensity || old.lightAngle != lightAngle ||
      old.background != background || old.transparent != transparent || old.realistic != realistic ||
      old.uprightYaw != uprightYaw || old.uprightPitch != uprightPitch ||
      old.stackYaw != stackYaw || old.stackPitch != stackPitch ||
      old.hardcover != hardcover ||
      old.rtl != rtl;
}
), '');
        _message = null;
      });
      if (old != null) old.dispose();
    } catch (e) { if (mounted) setState(() => _message = 'تصویر قابل خواندن نیست: ' + e.toString()); }
  }

  Future<void> _savePng() async {
    if (!_layersReady || _busy) return;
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
          name: _fileName + '_3d_mockup', bytes: data.buffer.asUint8List(),
          fileExtension: 'png', mimeType: MimeType.png,
        );
      } finally { image.dispose(); }
      if (mounted) setState(() => _message = 'فایل PNG موکاپ ذخیره شد.');
    } catch (e) { if (mounted) setState(() => _message = 'ذخیره‌سازی ناموفق بود: ' + e.toString()); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Widget _preview() => RepaintBoundary(
    key: _previewKey,
    child: SizedBox(
      width: 720, height: 500,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanUpdate: (d) => setState(() {
          _cameraYaw = (_cameraYaw + d.delta.dx * .009).clamp(-math.pi, math.pi).toDouble();
          _cameraPitch = (_cameraPitch - d.delta.dy * .007).clamp(-1.0, 1.0).toDouble();
        }),
        child: CustomPaint(painter: FourLayerBookMockupPainter(
          uprightCover: _uprightCover!, uprightSpine: _uprightSpine!, stackTopCover: _stackCover!, stackSpine: _stackSpine!, rtl: _rtl,
          widthCm: _w, heightCm: _h, spineCm: _d, hardcover: _hardcover,
          boardOverhangCm: _hardcover ? _boardOverhangValue : 0, boardThicknessCm: _hardcover ? _boardThicknessValue : 0,
          cameraYaw: _cameraYaw, cameraPitch: _cameraPitch, cameraZoom: _cameraZoom,
          lightIntensity: _lightIntensity, lightAngle: _lightAngle,
          background: _bg, transparent: _background == 0, realistic: _realistic,
          uprightYaw: _uprightYaw, uprightPitch: _uprightPitch,
          stackYaw: _stackYaw, stackPitch: _stackPitch,
        )), 
      ),
    ),
  );

  Widget _cameraSlider(String label, double value, double min, double max, ValueChanged<double> changed) =>
    Row(children: [SizedBox(width: 145, child: Text(label, style: const TextStyle(fontSize: 12))),
      Expanded(child: Slider(value: value.clamp(min, max).toDouble(), min: min, max: max, onChanged: changed))]);

  Widget _field(String label, TextEditingController c, String suffix, {ValueChanged<String>? changed}) =>
    TextField(controller: c, keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: changed, decoration: InputDecoration(labelText: label, suffixText: suffix,
      border: const OutlineInputBorder(), isDense: true));

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('کارگاه ساخت موکاپ جلد کتاب'), centerTitle: true),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Center(child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: ListView(padding: const EdgeInsets.all(22), children: [
            Card(elevation: 0, child: Padding(padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('۱. بارگذاری چهار لایهٔ مستقل موکاپ', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Wrap(spacing: 10, runSpacing: 10, children: [
                  FilledButton.tonalIcon(onPressed: _busy ? null : () => _pickLayer('uprightCover'), icon: const Icon(Icons.image), label: Text(_uprightCover == null ? '۱. روی جلد ایستاده' : '✓ روی جلد ایستاده')),
                  FilledButton.tonalIcon(onPressed: _busy ? null : () => _pickLayer('uprightSpine'), icon: const Icon(Icons.view_sidebar), label: Text(_uprightSpine == null ? '۲. عطف جلد ایستاده' : '✓ عطف جلد ایستاده')),
                  FilledButton.tonalIcon(onPressed: _busy ? null : () => _pickLayer('stackCover'), icon: const Icon(Icons.layers), label: Text(_stackCover == null ? '۳. روی جلد خوابیده' : '✓ روی جلد خوابیده')),
                  FilledButton.tonalIcon(onPressed: _busy ? null : () => _pickLayer('stackSpine'), icon: const Icon(Icons.view_week), label: Text(_stackSpine == null ? '۴. عطف جلد خوابیده' : '✓ عطف جلد خوابیده')),
                ]),
                Text(_layersReady ? 'هر چهار لایه بارگذاری شده‌اند.' : 'برای نمایش مدل نهایی، هر چهار تصویر را جداگانه بارگذاری کنید.', style: const TextStyle(fontSize: 12)),
                const Divider(height: 28),
                const Text('۲. مشخصات واقعی کتاب', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                LayoutBuilder(builder: (context, c) {
                  final cut = DropdownButtonFormField<String>(
                    value: _cut, isExpanded: true,
                    decoration: const InputDecoration(labelText: 'قطع کتاب', border: OutlineInputBorder()),
                    items: _cuts.entries.map((e) => DropdownMenuItem(value: e.key,
                      child: Text(e.value.label + ' (' + e.value.width.toString() + ' × ' + e.value.height.toString() + ' cm)'))).toList(),
                    onChanged: (v) { if (v != null) setState(() {
                      _cut = v;
                      if (v != 'custom') {
                        _width.text = _cuts[v]!.width.toString();
                        _height.text = _cuts[v]!.height.toString();
                      }
                    }); },
                  );
                  final spine = _field('ضخامت واقعی عطف', _spine, 'cm', changed: (_) => setState(() {}));
                  if (c.maxWidth < 650) return Column(children: [cut, const SizedBox(height: 12), spine]);
                  return Row(children: [Expanded(child: cut), const SizedBox(width: 12), Expanded(child: spine)]);
                }),
                const SizedBox(height: 10),
                Text('ابعاد: ' + _w.toStringAsFixed(1) + ' × ' + _h.toStringAsFixed(1) + ' سانتی‌متر | عطف: ' + _d.toStringAsFixed(2) + ' سانتی‌متر'),
                const Text('ضخامت عطف مستقیماً در عمق هندسی کتاب اعمال می‌شود؛ تعداد صفحات جایگزین اندازه‌گیری عطف نیست.', style: TextStyle(fontSize: 12)),
                const SizedBox(height: 12),
                LayoutBuilder(builder: (context, c) {
                  final width = _field('عرض کتاب', _width, 'cm', changed: (_) => setState(() => _cut = 'custom'));
                  final height = _field('ارتفاع کتاب', _height, 'cm', changed: (_) => setState(() => _cut = 'custom'));
                  if (c.maxWidth < 650) return Column(children: [width, const SizedBox(height: 12), height]);
                  return Row(children: [Expanded(child: width), const SizedBox(width: 12), Expanded(child: height)]);
                }),
                const Divider(height: 28),
                const Text('۳. نوع جلد', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('شومیز'), icon: Icon(Icons.menu_book_outlined)),
                    ButtonSegment(value: true, label: Text('جلد سخت'), icon: Icon(Icons.book)),
                  ],
                  selected: <bool>{_hardcover},
                  onSelectionChanged: (v) => setState(() => _hardcover = v.first),
                ),
                if (_hardcover) ...[
                  const SizedBox(height: 10),
                  LayoutBuilder(builder: (context, c) {
                    final overhang = _field('لب‌گردانی جلد نسبت به صفحات', _boardOverhang, 'cm', changed: (_) => setState(() {}));
                    final board = _field('ضخامت تختهٔ جلد', _boardThickness, 'cm', changed: (_) => setState(() {}));
                    if (c.maxWidth < 650) return Column(children: [overhang, const SizedBox(height: 10), board]);
                    return Row(children: [Expanded(child: overhang), const SizedBox(width: 12), Expanded(child: board)]);
                  }),
                  const Text('در حالت جلد سخت، تختهٔ جلد کمی از بلوک صفحات بیرون می‌زند و لبهٔ ضخیم‌تری دارد.', style: TextStyle(fontSize: 12)),
                ] else
                  const Text('جلد شومیز انعطاف‌پذیر و هم‌سطح‌تر با بلوک صفحات نمایش داده می‌شود.', style: TextStyle(fontSize: 12)),
                const Divider(height: 28),
                const Text('۴. سبک موکاپ', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('واقع‌گرایانه'), icon: Icon(Icons.view_in_ar)),
                    ButtonSegment(value: false, label: Text('ساده و سبک'), icon: Icon(Icons.layers_outlined)),
                  ],
                  selected: <bool>{_realistic},
                  onSelectionChanged: (v) => setState(() => _realistic = v.first),
                ),
                const Divider(height: 28),
                const Text('۴. چیدمان موکاپ', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                const InputDecorator(
                  decoration: InputDecoration(border: OutlineInputBorder(), labelText: 'ترکیب ثابت کارگاه'),
                  child: Text('سه جلد خوابیده روی هم + یک جلد ایستاده (دقیقاً چهار جلد)'),
                ),
                const Divider(height: 28),
                const Text('۴. جهت صحافی', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('راست‌صحافی'), icon: Icon(Icons.format_textdirection_r_to_l)),
                    ButtonSegment(value: false, label: Text('چپ‌صحافی'), icon: Icon(Icons.format_textdirection_l_to_r)),
                  ],
                  selected: <bool>{_rtl},
                  onSelectionChanged: (v) => setState(() {
                     _rtl = v.first;
                     _uprightYaw = _rtl ? -.65 : .65;
                     _stackYaw = _rtl ? -.65 : .65;
                   }),
                ),
                const Divider(height: 28),
                const Text('۵. پس‌زمینه خروجی', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  value: _background, decoration: const InputDecoration(border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('شفاف واقعی (PNG Alpha)')),
                    DropdownMenuItem(value: 1, child: Text('کرم استودیویی')),
                    DropdownMenuItem(value: 2, child: Text('سرمه‌ای تیره')),
                    DropdownMenuItem(value: 3, child: Text('سفید')),
                  ],
                  onChanged: (v) { if (v != null) setState(() => _background = v); },
                ),
              ]),
            )),
            const SizedBox(height: 18),
            Card(elevation: 0, color: colors.surfaceContainerHighest.withOpacity(.55),
              child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
                const Text('۶. پیش‌نمایش سه‌بعدی قابل چرخش', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text('برای چرخاندن کتاب، نشانگر را روی تصویر بکشید.', style: TextStyle(fontSize: 12)),
                const SizedBox(height: 10),
                Center(child: FittedBox(fit: BoxFit.contain, child: !_layersReady
                  ? Container(width: 720, height: 500, alignment: Alignment.center,
                    decoration: BoxDecoration(border: Border.all(color: colors.outlineVariant), borderRadius: BorderRadius.circular(14)),
                    child: const Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.view_in_ar_outlined, size: 64), SizedBox(height: 10),
                      Text('پس از بارگذاری جلد، مدل سه‌بعدی قابل چرخش ساخته می‌شود'),
                    ]))
                  : _preview())),
                const Align(alignment: Alignment.centerRight,
                  child: Text('تنظیم دوربین مجازی', style: TextStyle(fontWeight: FontWeight.bold))),
                const Text('با کشیدن تصویر یا لغزنده‌ها، دوربین را آزادانه در اطراف کتاب حرکت دهید.', style: TextStyle(fontSize: 12)),
                _cameraSlider('چرخش افقی دوربین', _cameraYaw, -math.pi, math.pi,
                  (v) => setState(() => _cameraYaw = v)),
                _cameraSlider('زاویه عمودی دوربین', _cameraPitch, -1.0, 1.0,
                  (v) => setState(() => _cameraPitch = v)),
                _cameraSlider('فاصله / بزرگ‌نمایی', _cameraZoom, .65, 1.65,
                  (v) => setState(() => _cameraZoom = v)),
                const Divider(height: 22),
                const Align(alignment: Alignment.centerRight,
                  child: Text('نورپردازی استودیویی', style: TextStyle(fontWeight: FontWeight.bold))),
                _cameraSlider('شدت نور', _lightIntensity, .25, 1.0,
                  (v) => setState(() => _lightIntensity = v)),
                _cameraSlider('جهت نور', _lightAngle, -math.pi, math.pi,
                  (v) => setState(() => _lightAngle = v)),
                Align(alignment: Alignment.centerLeft, child: TextButton.icon(
                  onPressed: () => setState(() { _cameraYaw = 0; _cameraPitch = 0; _cameraZoom = 1; _lightIntensity = .72; _lightAngle = -.65; }),
                  icon: const Icon(Icons.restart_alt), label: const Text('بازنشانی دوربین و نور'))),
                const Divider(height: 22),
                const Align(alignment: Alignment.centerRight,
                  child: Text('تنظیم مستقل زاویه اجزای کتاب', style: TextStyle(fontWeight: FontWeight.bold))),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('کتاب ایستاده'), icon: Icon(Icons.book)),
                    ButtonSegment(value: false, label: Text('سه جلد خوابیده'), icon: Icon(Icons.layers)),
                  ],
                  selected: <bool>{_adjustingUpright},
                  onSelectionChanged: (v) => setState(() => _adjustingUpright = v.first),
                ),
                Row(children: [
                  const Text('چرخش افقی'),
                  Expanded(child: Slider(
                    value: (_adjustingUpright ? _uprightYaw : _stackYaw).clamp(-1.2, 1.2).toDouble(),
                    min: -1.2, max: 1.2,
                    onChanged: (v) => setState(() {
                      if (_adjustingUpright) { _uprightYaw = v; } else { _stackYaw = v; }
                    })),
                  ),
                ]),
                Row(children: [
                  const Text('زاویه عمودی'),
                  Expanded(child: Slider(
                    value: _adjustingUpright ? _uprightPitch : _stackPitch,
                    min: -.85, max: .85,
                    onChanged: (v) => setState(() {
                      if (_adjustingUpright) { _uprightPitch = v; } else { _stackPitch = v; }
                    })),
                  ),
                  IconButton(tooltip: 'بازنشانی زاویه همین بخش', onPressed: () => setState(() {
                    if (_adjustingUpright) {
                      _uprightYaw = _rtl ? -.65 : .65; _uprightPitch = .34;
                    } else {
                      _stackYaw = _rtl ? -.65 : .65; _stackPitch = .34;
                    }
                  }), icon: const Icon(Icons.center_focus_strong)),
                ]),
                FilledButton.icon(
                  onPressed: !_layersReady || _busy ? null : _savePng,
                  icon: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save_alt),
                  label: Text(_busy ? 'در حال ساخت PNG...' : 'ذخیره خروجی PNG'),
                ),
                if (_message != null) ...[const SizedBox(height: 12), SelectableText(_message!, textAlign: TextAlign.center)],
              ]))),
            const Padding(padding: EdgeInsets.only(top: 12), child: Text(
              'مدل با مختصات سه‌بعدی، دوربین پرسپکتیو و سطوح مستقل جلد، عطف، پشت جلد و صفحات رندر می‌شود. تصویر جلد بدون کشیدگی یا برش روی سطح جلو نگاشت می‌شود.',
              textAlign: TextAlign.center)),
          ]),
        )),
      ),
    );
  }
}

class _V3 {
  const _V3(this.x, this.y, this.z);
  final double x, y, z;
  _V3 operator +(_V3 b) => _V3(x + b.x, y + b.y, z + b.z);
}
class _P3 {
  const _P3(this.point, this.depth);
  final Offset point;
  final double depth;
}
class _Face3 {
  const _Face3(
    this.vertices,
    this.color, {
    this.texture = false,
    this.textureImage,
    this.textureSource,
    this.textureScaleX = 1.0,
    this.textureScaleY = 1.0,
    this.stroke = true,
  });
  final List<_V3> vertices;
  final Color color;
  final bool texture;
  final bool stroke;
  final ui.Image? textureImage;
  final Rect? textureSource;
  final double textureScaleX, textureScaleY;
}
class _Book3 {
  const _Book3(
    this.position, this.flat, this.width, this.height, this.depth, {
    this.localYaw = 0,
    this.upperStack = false,
  });
  final _V3 position;
  final bool flat;
  final double width, height, depth;
  // A small per-book yaw gives each volume its own natural, staggered pose.
  final double localYaw;
  final bool upperStack;
}

class _Book3DPainter extends CustomPainter {
  const _Book3DPainter({
    required this.cover, required this.coverBackground, required this.rtl, required this.scene,
    required this.background, required this.transparent, required this.realistic,
    required this.hardcover, required this.boardOverhangCm, required this.boardThicknessCm,
    required this.widthCm, required this.heightCm, required this.spineCm,
    required this.uprightYaw, required this.uprightPitch,
    required this.stackYaw, required this.stackPitch,
    this.cameraYaw = 0, this.cameraPitch = 0, this.cameraZoom = 1,
    this.lightIntensity = .72, this.lightAngle = -.65,
    this.uprightCover,
    this.uprightSpine,
    this.stackTopCover,
    this.stackSpine,
    this.uprightCoverScaleX = 1.0, this.uprightCoverScaleY = 1.0,
    this.uprightSpineScaleX = 1.0, this.uprightSpineScaleY = 1.0,
    this.stackTopCoverScaleX = 1.0, this.stackTopCoverScaleY = 1.0,
    this.stackSpineScaleX = 1.0, this.stackSpineScaleY = 1.0,
  });
  final ui.Image? cover;
  final ui.Image? uprightCover, uprightSpine;
  final ui.Image? stackTopCover, stackSpine;
  final double uprightCoverScaleX, uprightCoverScaleY, uprightSpineScaleX, uprightSpineScaleY;
  final double stackTopCoverScaleX, stackTopCoverScaleY;
  final double stackSpineScaleX, stackSpineScaleY;
  final Color coverBackground;
  final bool rtl, transparent, realistic, hardcover;
  final double boardOverhangCm, boardThicknessCm;
  final int scene;
  final Color background;
  final double widthCm, heightCm, spineCm;
  final double uprightYaw, uprightPitch, stackYaw, stackPitch;
  final double cameraYaw, cameraPitch, cameraZoom, lightIntensity, lightAngle;
  static const double _focal = 1200, _camera = 900;

  @override
  void paint(Canvas canvas, Size size) {
    if (!transparent) {
      canvas.drawRect(Offset.zero & size, Paint()..shader = ui.Gradient.linear(
        Offset(size.width * (.5 + .45 * math.cos(lightAngle)), size.height * (.5 + .45 * math.sin(lightAngle))),
        Offset(size.width * (.5 - .45 * math.cos(lightAngle)), size.height * (.5 - .45 * math.sin(lightAngle))),
        [Color.lerp(background, Colors.white, lightIntensity * .10)!, Color.lerp(background, Colors.black, (1 - lightIntensity) * .18)!]));
    }
    final renderFaces = <({List<_P3> points, _Face3 face})>[];
    final books = _books();

    // A soft contact shadow beneath the complete stack. It is painted on
    // the transparent canvas, so the exported PNG keeps real alpha outside
    // the books and their natural shadow.
    if (((scene == 2 && books.length == 3) || (scene == 3 && books.length == 4)) && realistic) {
      final bottomY = books.first.position.y - books.first.depth / 2 - .7;
      final shadowBook = _Book3(
        _V3(0, bottomY, 0), true, books.first.width + 14,
        books.first.height + 18, .5,
      );
      final shadowVertices = [
        _V3(-shadowBook.width / 2, -shadowBook.height / 2, 0),
        _V3(shadowBook.width / 2, -shadowBook.height / 2, 0),
        _V3(shadowBook.width / 2, shadowBook.height / 2, 0),
        _V3(-shadowBook.width / 2, shadowBook.height / 2, 0),
      ];
      final shadowPath = Path()
        ..addPolygon(shadowVertices.map((v) =>
          _project(_cameraPoint(_world(v, shadowBook), shadowBook)).point).toList(), true);
      canvas.drawShadow(shadowPath, const Color(0x99000000), 15, true);
    }

    for (final book in books) {
      for (final face in _faces(book)) {
        final points = face.vertices.map((v) => _project(_cameraPoint(_world(v, book), book))).toList();
        if (points.every((p) => p.depth >= _camera - 2)) continue;
        renderFaces.add((points: points, face: face));
      }
    }
    renderFaces.sort((a, b) => _averageDepth(a.points).compareTo(_averageDepth(b.points)));
    for (final item in renderFaces) {
      final points = item.points.map((p) => p.point).toList();
      final path = Path()..addPolygon(points, true);
      final center = points.fold<Offset>(Offset.zero, (sum, p) => sum + p) / points.length.toDouble();
      final lightProjection = (center.dx - size.width / 2) * math.cos(lightAngle) +
          (size.height / 2 - center.dy) * math.sin(lightAngle);
      final lightFactor = (0.78 + lightIntensity * 0.22 *
          (lightProjection / math.max(size.width, size.height)).clamp(-0.5, 0.5)).clamp(0.62, 1.0).toDouble();
      if (item.face.texture) {
        _drawTexture(
          canvas,
          points,
          image: item.face.textureImage,
          sourceRect: item.face.textureSource,
          scaleX: item.face.textureScaleX,
          scaleY: item.face.textureScaleY,
          lightFactor: lightFactor,
          drawOutline: item.face.stroke,
        );
      } else {
        final paint = Paint()..color = Color.lerp(Colors.black, item.face.color, lightFactor)!;
        if (realistic && item.face.color == const Color(0xFF37312D)) {
          paint.shader = ui.Gradient.linear(points.first, points.last,
            const [Color(0xFF17191D), Color(0xFF756B60), Color(0xFF252321)]);
        }
        canvas.drawPath(path, paint);
        if (item.face.stroke) {
          canvas.drawPath(path, Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .7
            ..color = Colors.black.withOpacity(.18));
        }
      }
    }
    _pageLines(canvas, books);
  }

  double _averageDepth(List<_P3> p) => p.fold<double>(0, (s, v) => s + v.depth) / p.length;

  List<_Book3> _books() {
    final w = widthCm * 10, h = heightCm * 10, d = spineCm * 10;
    if (scene == 0) return [_Book3(const _V3(0, -8, 0), false, w, h, d)];
    // Shared dimensions and offsets for the built-in geometric mockup renderer.
    // No external PSD or template file is required.
    // Keep stacked volumes in contact; a deliberate gap reads as an
    // unwanted extra layer in the preview and exposes the spine ends.
    const stackGap = 0.0;
    final offsets = <(double x, double z, double yaw)>[
      (-w * .045, h * .035, -.045), // bottom book
      ( w * .045, -h * .025, .045), // top book
    ];

    if (scene == 1) {
      return [
        for (var i = 0; i < 2; i++)
          _Book3(
            _V3(offsets[i].$1, -42 + i * (d + stackGap), offsets[i].$2),
            true, w, h, d, localYaw: offsets[i].$3, upperStack: i == 1,
          ),
      ];
    }

    if (scene == 3) {
      // Three horizontal volumes form the base, with one upright book
      // standing on the top volume: exactly four books in the preview.
      final topStackY = (d + stackGap) + d / 2;
      final uprightCenterY = topStackY + h / 2;
      final uprightOffset = offsets[1];
      return [
        for (var i = 0; i < 3; i++)
          _Book3(
            _V3(
              (i - 1) * w * .035,
              (i - 1) * (d + stackGap),
              (1 - i) * h * .018,
            ),
            true, w, h, d,
            localYaw: (i - 1) * .035,
            upperStack: i == 2,
          ),
        _Book3(
          _V3(uprightOffset.$1, uprightCenterY, uprightOffset.$2),
          false, w, h, d,
        ),
      ];
    }

    // The second horizontal volume is the support plane for the upright book.
    final stackTop = .5 * d + stackGap;
    final uprightCenterY = stackTop + h / 2;
    final topOffset = offsets[1];

    return [
      for (var i = 0; i < 2; i++)
        _Book3(
          _V3(offsets[i].$1, (i - .5) * (d + stackGap), offsets[i].$2),
          true, w, h, d, localYaw: offsets[i].$3, upperStack: i == 1,
        ),
      _Book3(
        _V3(topOffset.$1, uprightCenterY, topOffset.$2),
        false, w, h, d,
      ),
    ];
  }

  List<_Face3> _faces(_Book3 b) {
    final coverW = b.width + (hardcover ? boardOverhangCm * 20 : 0);
    final coverH = b.height + (hardcover ? boardOverhangCm * 20 : 0);
    final coverD = b.depth + (hardcover ? boardThicknessCm * 20 : 0);
    final x = coverW / 2, y = coverH / 2, z = coverD / 2;
    final pageX = b.width / 2, pageY = b.height / 2, pageZ = b.depth / 2;
    final front = [_V3(-x,-y,z), _V3(x,-y,z), _V3(x,y,z), _V3(-x,y,z)];
    final back = [_V3(x,-y,-z), _V3(-x,-y,-z), _V3(-x,y,-z), _V3(x,y,-z)];
    // The page block keeps its measured size; only the hard-cover boards
    // overhang it, so the object reads as a bound book rather than a larger box.
    final left = [_V3(-pageX,-pageY,pageZ), _V3(-pageX,-pageY,-pageZ), _V3(-pageX,pageY,-pageZ), _V3(-pageX,pageY,pageZ)];
    final right = [_V3(pageX,-pageY,-pageZ), _V3(pageX,-pageY,pageZ), _V3(pageX,pageY,pageZ), _V3(pageX,pageY,-pageZ)];
    final top = [_V3(-x,y,z), _V3(x,y,z), _V3(x,y,-z), _V3(-x,y,-z)];
    final bottom = [_V3(-x,-y,-z), _V3(x,-y,-z), _V3(x,-y,z), _V3(-x,-y,z)];
    return [
      _Face3(
        front,
        const Color(0xFF302B27),
        // One horizontal-cover input is shared by both horizontal books.
        // No separate fifth artwork surface or image input is rendered.
        texture: true,
        textureImage: b.flat ? stackTopCover : uprightCover,
        textureScaleX: b.flat ? stackTopCoverScaleX : uprightCoverScaleX,
        textureScaleY: b.flat ? stackTopCoverScaleY : uprightCoverScaleY,
      ),
      _Face3(back, const Color(0xFF39332F)),
      // All books use the same straight, full-length spine geometry.
      // The former segmented bowed spine made the lower horizontal volume
      // appear semicircular and could leave an uncovered strip at its end.
      _flatSpineFace(
        b,
        rtl ? 1.0 : -1.0,
        coverW,
        coverH,
        coverD,
        textureImage: b.flat ? stackSpine : uprightSpine,
        textureScaleY: b.flat ? stackSpineScaleY : uprightSpineScaleY,
      ),
      _Face3(rtl ? left : right, const Color(0xFFE9E1D2)),
      _Face3(top, const Color(0xFFF0E9DA)),
      _Face3(bottom, const Color(0xFFD8CFBF)),
    ];
  }

  _Face3 _flatSpineFace(
    _Book3 book,
    double side,
    double coverWidth,
    double coverHeight,
    double coverDepth, {
    ui.Image? textureImage,
    double textureScaleY = 1.0,
  }) {
    // The spine must meet the outer cover edge, including any hardcover
    // overhang. Using the inner page-block width leaves a visible end gap.
    final x = side * coverWidth / 2;
    final halfHeight = coverHeight / 2;
    final halfDepth = coverDepth / 2;
    return _Face3(
      [
        _V3(x, -halfHeight, -halfDepth),
        _V3(x, -halfHeight, halfDepth),
        _V3(x, halfHeight, halfDepth),
        _V3(x, halfHeight, -halfDepth),
      ],
      const Color(0xFF37312D),
      texture: textureImage != null,
      textureImage: textureImage,
      textureScaleX: 1.0,
      textureScaleY: textureScaleY,
      stroke: false,
    );
  }

  List<_Face3> _roundedSpineFaces(
    _Book3 book,
    double side,
    double coverHeight,
    double coverDepth, {
    ui.Image? textureImage,
    double textureScaleX = 1.0,
    double textureScaleY = 1.0,
  }) {
    const segments = 12;
    final halfWidth = book.width / 2;
    final halfHeight = coverHeight / 2;
    final halfDepth = coverDepth / 2;
    // The spine bows outward most at its centre and blends into both covers.
    // Keep the radius proportional to the real book thickness, with a small
    // minimum so thin books do not look like sharp cardboard boxes.
    final radius = math.max(1.2, math.min(coverDepth * .30, 7.0)).toDouble();
    final faces = <_Face3>[];

    _V3 point(double t, double y) {
      final bow = radius * math.sin(math.pi * t);
      final x = side * (halfWidth + bow);
      final z = halfDepth - coverDepth * t;
      return _V3(x, y, z);
    }

    final horizontalScale = textureScaleX.clamp(0.1, 2.0).toDouble();
    final activeStart = (1 - horizontalScale) / 2;
    final activeEnd = activeStart + horizontalScale;
    for (var i = 0; i < segments; i++) {
      final t0 = i / segments;
      final t1 = (i + 1) / segments;
      final mid = (t0 + t1) / 2;
      // Use the sampled printed-cover background as the spine's base hue.
      // Graduated lighting preserves the rounded form and clearly shows the
      // measurable spine width without introducing an unrelated fixed colour.
      final light = .72 + .22 * math.sin(math.pi * mid);
      final base = Color.lerp(
        Color.lerp(coverBackground, Colors.black, .16)!,
        Color.lerp(coverBackground, Colors.white, .18)!,
        light.clamp(0.0, 1.0).toDouble(),
      )!;
      final overlapStart = math.max(t0, activeStart).toDouble();
      final overlapEnd = math.min(t1, activeEnd).toDouble();
      void addBaseFace(double from, double to) {
        if (to <= from) return;
        faces.add(_Face3([
          point(to, -halfHeight),
          point(from, -halfHeight),
          point(from, halfHeight),
          point(to, halfHeight),
        ], base, stroke: false));
      }

      if (textureImage == null || overlapEnd <= overlapStart) {
        addBaseFace(t0, t1);
        continue;
      }
      // Fill only the parts outside the artwork with the sampled spine hue.
      // No overlapping base/texture polygons means painter depth sorting
      // cannot accidentally cover the uploaded artwork.
      addBaseFace(t0, overlapStart);
      addBaseFace(overlapEnd, t1);

      // Scale the artwork across the whole curved spine, not separately
      // inside each tiny segment. This keeps the printed image continuous.
      final sourceLeft = textureImage.width *
          (1 - (overlapEnd - activeStart) / horizontalScale);
      final sourceRight = textureImage.width *
          (1 - (overlapStart - activeStart) / horizontalScale);
      faces.add(_Face3([
        point(overlapEnd, -halfHeight),
        point(overlapStart, -halfHeight),
        point(overlapStart, halfHeight),
        point(overlapEnd, halfHeight),
      ], base,
        stroke: false,
        texture: true,
        textureImage: textureImage,
        textureScaleY: textureScaleY,
        textureSource: Rect.fromLTWH(
          sourceLeft,
          0,
          sourceRight - sourceLeft,
          textureImage.height.toDouble(),
        ),
      ));
    }
    return faces;
  }

  _V3 _world(_V3 v, _Book3 b) {
    var p = v;
    if (b.flat) {
      const a = -math.pi / 2;
      final c = math.cos(a), s = math.sin(a);
      p = _V3(p.x, p.y * c - p.z * s, p.y * s + p.z * c);
    }
    // Rotate each lying volume slightly around its own vertical axis before
    // applying the camera. This creates a natural staggered stack while
    // preserving independent camera controls for the upright book.
    if (b.localYaw != 0) {
      final c = math.cos(b.localYaw), s = math.sin(b.localYaw);
      p = _V3(p.x * c + p.z * s, p.y, -p.x * s + p.z * c);
    }
    return p + b.position;
  }

  _V3 _cameraPoint(_V3 p, _Book3 book) {
    // Rotate each book around its own centre, not around the scene origin.
    // This keeps the upright book's placement fixed while adjusting the
    // horizontal stack, and prevents either adjustment from shifting the
    // other part of the three-book composition.
    final yaw = book.flat ? stackYaw : uprightYaw;
    final pitch = book.flat ? stackPitch : uprightPitch;
    final local = _V3(p.x - book.position.x, p.y - book.position.y, p.z - book.position.z);
    final cy = math.cos(yaw), sy = math.sin(yaw);
    final x = local.x * cy + local.z * sy;
    final z = -local.x * sy + local.z * cy;
    final cp = math.cos(pitch), sp = math.sin(pitch);
    final rotated = _V3(
      x,
      local.y * cp - z * sp,
      local.y * sp + z * cp,
    );
    final objectPoint = rotated + book.position;
    final cyCamera = math.cos(cameraYaw), syCamera = math.sin(cameraYaw);
    final cameraX = objectPoint.x * cyCamera + objectPoint.z * syCamera;
    final cameraZ = -objectPoint.x * syCamera + objectPoint.z * cyCamera;
    final cpCamera = math.cos(cameraPitch), spCamera = math.sin(cameraPitch);
    return _V3(cameraX, objectPoint.y * cpCamera - cameraZ * spCamera,
      objectPoint.y * spCamera + cameraZ * cpCamera);
  }

  _P3 _project(_V3 p) {
    final divisor = math.max(120.0, _camera / cameraZoom - p.z);
    final scale = _focal / divisor;
    final targetY = (scene == 2 || scene == 3) ? 355.0 : 258.0;
    return _P3(Offset(360 + p.x * scale, targetY - p.y * scale), p.z);
  }

  void _drawTexture(
    Canvas canvas,
    List<Offset> q, {
    ui.Image? image,
    Rect? sourceRect,
    double scaleX = 1.0,
    double scaleY = 1.0,
    double lightFactor = 1.0,
    bool drawOutline = true,
  }) {
    final texture = image ?? cover;
    if (texture == null) {
      canvas.drawPath(
        Path()..addPolygon(q, true),
        Paint()..color = const Color(0xFF302B27),
      );
      return;
    }
    final faceW = _len(q[0], q[1]);
    final faceH = math.max(1.0, _len(q[0], q[3]));
    final imageRatio = texture.width / texture.height;
    final faceRatio = faceW / faceH;
    var l = 0.0, r = 1.0, t = 0.0, b = 1.0;
    if (sourceRect == null) {
      if (imageRatio > faceRatio) {
        final fit = faceRatio / imageRatio;
        t = (1 - fit) / 2;
        b = 1 - t;
      } else {
        final fit = imageRatio / faceRatio;
        l = (1 - fit) / 2;
        r = 1 - l;
      }
    }
    Offset point(double u, double v) {
      final top = Offset.lerp(q[3], q[2], u)!;
      final bottom = Offset.lerp(q[0], q[1], u)!;
      return Offset.lerp(top, bottom, v)!;
    }
    final insetX = (1 - scaleX.clamp(0.1, 2.0)) / 2;
    final insetY = (1 - scaleY.clamp(0.1, 2.0)) / 2;
    final u0 = l + (r - l) * insetX, u1 = r - (r - l) * insetX;
    final v0 = t + (b - t) * insetY, v1 = b - (b - t) * insetY;
    final p0 = point(u0, v0), p1 = point(u1, v0);
    final p2 = point(u1, v1), p3 = point(u0, v1);
    final clip = Path()..addPolygon(q, true);
    canvas.drawPath(clip, Paint()..color = const Color(0xFF292522));
    final src = sourceRect ??
        Rect.fromLTWH(0, 0, texture.width.toDouble(), texture.height.toDouble());
    final vertices = ui.Vertices(
      ui.VertexMode.triangles,
      [p0, p1, p2, p0, p2, p3],
      textureCoordinates: [
        Offset(src.left, src.top),
        Offset(src.right, src.top),
        Offset(src.right, src.bottom),
        Offset(src.left, src.top),
        Offset(src.right, src.bottom),
        Offset(src.left, src.bottom),
      ],
    );
    final shader = ui.ImageShader(
      texture,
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
    canvas.drawVertices(
      vertices,
      ui.BlendMode.srcOver,
      Paint()..shader = shader
        ..colorFilter = ColorFilter.mode(
          Color.fromARGB(255, (255 * lightFactor).round(), (255 * lightFactor).round(), (255 * lightFactor).round()),
          BlendMode.modulate,
        )
        ..filterQuality = FilterQuality.high,
    );
    canvas.restore();
    if (realistic && drawOutline) {
      canvas.drawPath(
        clip,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = Colors.black.withOpacity(.28),
      );
    }
  }

  double _len(Offset a, Offset b) => math.sqrt(math.pow(a.dx-b.dx,2) + math.pow(a.dy-b.dy,2));

  void _pageLines(Canvas canvas, List<_Book3> books) {
    final paint = Paint()..color = const Color(0xFFB8AD9B).withOpacity(.48)..strokeWidth = .65;
    for (final book in books) {
      final x = rtl ? -book.width / 2 : book.width / 2;
      for (var i = 1; i < 16; i++) {
        final y = -book.height / 2 + book.height * i / 16;
        final a = _project(_cameraPoint(_world(_V3(x,y,-book.depth/2), book), book));
        final b = _project(_cameraPoint(_world(_V3(x,y,book.depth/2), book), book));
        canvas.drawLine(a.point, b.point, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Book3DPainter old) =>
    old.cover != cover ||
    old.coverBackground != coverBackground ||
    old.uprightCover != uprightCover ||
    old.uprightSpine != uprightSpine ||
    old.stackTopCover != stackTopCover ||
    old.stackSpine != stackSpine ||
    old.uprightCoverScaleX != uprightCoverScaleX ||
    old.uprightCoverScaleY != uprightCoverScaleY ||
    old.uprightSpineScaleX != uprightSpineScaleX ||
    old.uprightSpineScaleY != uprightSpineScaleY ||
    old.stackTopCoverScaleX != stackTopCoverScaleX ||
    old.stackTopCoverScaleY != stackTopCoverScaleY ||
    old.stackSpineScaleX != stackSpineScaleX ||
    old.stackSpineScaleY != stackSpineScaleY ||
    old.rtl != rtl || old.scene != scene ||
    old.background != background || old.transparent != transparent ||
    old.realistic != realistic || old.hardcover != hardcover ||
    old.boardOverhangCm != boardOverhangCm ||
    old.boardThicknessCm != boardThicknessCm ||
    old.widthCm != widthCm || old.heightCm != heightCm ||
    old.spineCm != spineCm || old.uprightYaw != uprightYaw ||
    old.uprightPitch != uprightPitch || old.stackYaw != stackYaw ||
    old.stackPitch != stackPitch || old.cameraYaw != cameraYaw ||
    old.cameraPitch != cameraPitch || old.cameraZoom != cameraZoom ||
    old.lightIntensity != lightIntensity || old.lightAngle != lightAngle;
}

/// Four independently supplied artwork inputs: upright cover and spine,
/// plus shared horizontal cover and spine artwork.
class FourLayerBookMockupPainter extends CustomPainter {
  FourLayerBookMockupPainter({
    required this.uprightCover,
    required this.uprightSpine,
    required this.stackTopCover,
    required this.stackSpine,
    required this.rtl,
    this.uprightCoverScaleX = 1.0,
    this.uprightCoverScaleY = 1.0,
    this.uprightSpineScaleX = 1.0,
    this.uprightSpineScaleY = 1.0,
    this.stackTopCoverScaleX = 1.0,
    this.stackTopCoverScaleY = 1.0,
    this.stackSpineScaleX = 1.0,
    this.stackSpineScaleY = 1.0,
    this.widthCm = 14.5,
    this.heightCm = 21.5,
    this.spineCm = 1.5,
    this.hardcover = false,
    this.boardOverhangCm = 0.35,
    this.boardThicknessCm = 0.30,
    this.cameraYaw = 0, this.cameraPitch = 0, this.cameraZoom = 1,
    this.lightIntensity = .72, this.lightAngle = -.65,
    this.background = Colors.transparent, this.transparent = true, this.realistic = true,
    this.uprightYaw = .65, this.uprightPitch = .34,
    this.stackYaw = .65, this.stackPitch = .34,
  }) : _delegate = _Book3DPainter(
          cover: null,
          coverBackground: const Color(0xFF5B5148),
          rtl: rtl,
          scene: 3,
          background: background,
          transparent: transparent,
          realistic: realistic,
          hardcover: hardcover,
          boardOverhangCm: boardOverhangCm,
          boardThicknessCm: boardThicknessCm,
          cameraYaw: cameraYaw, cameraPitch: cameraPitch, cameraZoom: cameraZoom,
          lightIntensity: lightIntensity, lightAngle: lightAngle,
          widthCm: widthCm,
          heightCm: heightCm,
          spineCm: spineCm,
          uprightYaw: uprightYaw,
          uprightPitch: uprightPitch,
          stackYaw: stackYaw,
          stackPitch: stackPitch,
          uprightCover: uprightCover,
          uprightSpine: uprightSpine,
          stackTopCover: stackTopCover,
          stackSpine: stackSpine,
          uprightCoverScaleX: uprightCoverScaleX,
          uprightCoverScaleY: uprightCoverScaleY,
          uprightSpineScaleX: uprightSpineScaleX,
          uprightSpineScaleY: uprightSpineScaleY,
          stackTopCoverScaleX: stackTopCoverScaleX,
          stackTopCoverScaleY: stackTopCoverScaleY,
          stackSpineScaleX: stackSpineScaleX,
          stackSpineScaleY: stackSpineScaleY,
        );

  final ui.Image? uprightCover, uprightSpine;
  final ui.Image? stackTopCover, stackSpine;
  final double uprightCoverScaleX, uprightCoverScaleY;
  final double uprightSpineScaleX, uprightSpineScaleY;
  final double stackTopCoverScaleX, stackTopCoverScaleY;
  final double stackSpineScaleX, stackSpineScaleY;
  final double widthCm, heightCm, spineCm;
  final double boardOverhangCm, boardThicknessCm;
  final double cameraYaw, cameraPitch, cameraZoom, lightIntensity, lightAngle;
  final Color background;
  final bool transparent, realistic;
  final double uprightYaw, uprightPitch, stackYaw, stackPitch;
  final bool rtl, hardcover;
  final _Book3DPainter _delegate;

  @override
  void paint(Canvas canvas, Size size) => _delegate.paint(canvas, size);

  @override
  bool shouldRepaint(covariant FourLayerBookMockupPainter old) =>
      old.uprightCover != uprightCover ||
      old.uprightSpine != uprightSpine ||
      old.stackTopCover != stackTopCover ||
      old.stackSpine != stackSpine ||
      old.uprightCoverScaleX != uprightCoverScaleX ||
      old.uprightCoverScaleY != uprightCoverScaleY ||
      old.uprightSpineScaleX != uprightSpineScaleX ||
      old.uprightSpineScaleY != uprightSpineScaleY ||
      old.stackTopCoverScaleX != stackTopCoverScaleX ||
      old.stackTopCoverScaleY != stackTopCoverScaleY ||
      old.stackSpineScaleX != stackSpineScaleX ||
      old.stackSpineScaleY != stackSpineScaleY ||
      old.widthCm != widthCm ||
      old.heightCm != heightCm ||
      old.spineCm != spineCm ||
      old.boardOverhangCm != boardOverhangCm ||
      old.boardThicknessCm != boardThicknessCm ||
      old.cameraYaw != cameraYaw || old.cameraPitch != cameraPitch || old.cameraZoom != cameraZoom ||
      old.lightIntensity != lightIntensity || old.lightAngle != lightAngle ||
      old.background != background || old.transparent != transparent || old.realistic != realistic ||
      old.uprightYaw != uprightYaw || old.uprightPitch != uprightPitch ||
      old.stackYaw != stackYaw || old.stackPitch != stackPitch ||
      old.hardcover != hardcover ||
      old.rtl != rtl;
}
