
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
  final GlobalKey _previewKey = GlobalKey();
  final TextEditingController _spineController = TextEditingController(text: '1.20');
  final TextEditingController _pagesController = TextEditingController(text: '200');
  Uint8List? _coverBytes;
  String _fileName = 'book_mockup';
  bool _rtl = true, _realistic = true, _busy = false;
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
    final parsed = double.tryParse(_spineController.text.trim().replaceAll(',', '.'));
    if (parsed == null || !parsed.isFinite) return 1.2;
    return parsed.clamp(0.2, 5.0).toDouble();
  }

  Color get _backgroundColor {
    switch (_background) {
      case 1: return const Color(0xFFE8E0D4);
      case 2: return const Color(0xFF263445);
      case 3: return Colors.white;
      default: return Colors.transparent;
    }
  }

  @override
  void dispose() {
    _spineController.dispose();
    _pagesController.dispose();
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
    if (file.bytes == null) {
      setState(() => _message = 'خواندن تصویر انتخاب‌شده ناموفق بود.');
      return;
    }
    setState(() {
      _coverBytes = file.bytes;
      _fileName = file.name.replaceAll(RegExp(r'\.[^.]+$'), '');
      _message = null;
    });
  }

  Widget _bookFace({required double height, double? forcedCoverWidth}) {
    final coverWidth = forcedCoverWidth ?? height * (_bookWidthCm / _bookHeightCm);
    // Spine width is calculated from the entered physical cm value and the selected trim height.
    final spineWidth = height * (_spineCm / _bookHeightCm);
    final spine = Container(
      width: spineWidth,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: _realistic
              ? const [Color(0xFF171717), Color(0xFF777777), Color(0xFF202020)]
              : const [Color(0xFF555555), Color(0xFF777777)],
        ),
      ),
    );
    final cover = ClipRRect(
      borderRadius: BorderRadius.circular(_realistic ? 3 : 0),
      child: Image.memory(
        _coverBytes!, width: coverWidth, height: height,
        fit: BoxFit.fill, filterQuality: FilterQuality.high,
      ),
    );
    return Row(
      textDirection: _rtl ? TextDirection.rtl : TextDirection.ltr,
      mainAxisSize: MainAxisSize.min,
      children: [if (_rtl) spine, cover, if (!_rtl) spine],
    );
  }

  Widget _standingBook() {
    const height = 270.0;
    return Transform(
      alignment: _rtl ? Alignment.centerRight : Alignment.centerLeft,
      transform: Matrix4.identity()
        ..setEntry(3, 2, _realistic ? 0.0015 : 0.0005)
        ..rotateY(_rtl ? -0.10 : 0.10)
        ..rotateZ(_realistic ? -0.025 : 0),
      child: Container(
        decoration: BoxDecoration(
          boxShadow: _realistic
              ? [BoxShadow(color: Colors.black.withOpacity(0.30), blurRadius: 20, offset: const Offset(10, 14))]
              : null,
        ),
        child: _bookFace(height: height),
      ),
    );
  }

  Widget _stackedBooks() {
    return SizedBox(
      width: 255, height: 190,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: List.generate(3, (index) => Positioned(
          bottom: index * 42.0,
          child: Transform.rotate(
            angle: _realistic ? (index.isEven ? -0.025 : 0.018) : 0,
            child: Container(
              decoration: BoxDecoration(
                boxShadow: _realistic
                    ? [BoxShadow(color: Colors.black.withOpacity(0.22), blurRadius: 10, offset: const Offset(5, 7))]
                    : null,
              ),
              child: _bookFace(height: 92, forcedCoverWidth: 205),
            ),
          ),
        )),
      ),
    );
  }

  Widget _mockupCanvas() {
    final color = _backgroundColor;
    return RepaintBoundary(
      key: _previewKey,
      child: Container(
        width: 650, height: 470,
        decoration: BoxDecoration(
          color: _background == 0 ? null : color,
          gradient: _realistic && _background != 0
              ? LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [color, Color.lerp(color, Colors.black, 0.12)!],
                )
              : null,
        ),
        child: Stack(children: [
          if (_realistic && _background != 0)
            Positioned(
              left: 55, right: 55, bottom: 25,
              child: Container(
                height: 2,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.12),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.16), blurRadius: 18, spreadRadius: 5)],
                ),
              ),
            ),
          if (_scene == 1 || _scene == 2)
            Positioned(
              left: 20, bottom: 28,
              child: Transform.scale(
                scale: _realistic ? 0.92 : 0.88,
                alignment: Alignment.bottomLeft,
                child: _stackedBooks(),
              ),
            ),
          if (_scene == 0 || _scene == 2)
            Positioned(right: 68, bottom: 40, child: _standingBook()),
        ]),
      ),
    );
  }

  Future<void> _savePng() async {
    if (_coverBytes == null || _busy) return;
    setState(() { _busy = true; _message = null; });
    try {
      await WidgetsBinding.instance.endOfFrame;
      final renderObject = _previewKey.currentContext?.findRenderObject();
      if (renderObject is! RenderRepaintBoundary) {
        throw StateError('پیش‌نمایش آماده نیست.');
      }
      final image = await renderObject.toImage(pixelRatio: 3);
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) throw StateError('ساخت تصویر PNG ناموفق بود.');
        await FileSaver.instance.saveFile(
          name: '\${_fileName}_mockup',
          bytes: data.buffer.asUint8List(),
          fileExtension: 'png',
          mimeType: MimeType.png,
        );
      } finally {
        image.dispose();
      }
      if (mounted) setState(() => _message = 'فایل PNG موکاپ ذخیره شد.');
    } catch (error) {
      if (mounted) setState(() => _message = 'ذخیره‌سازی ناموفق بود: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
  );

  Widget _numberField({
    required String label,
    required TextEditingController controller,
    required String suffix,
    TextInputType keyboardType = TextInputType.number,
    void Function(String)? onChanged,
  }) => TextField(
    controller: controller,
    keyboardType: keyboardType,
    onChanged: onChanged,
    decoration: InputDecoration(labelText: label, suffixText: suffix, border: const OutlineInputBorder(), isDense: true),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle('۱. انتخاب تصویر جلد'),
                        Wrap(
                          spacing: 12, runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            FilledButton.icon(
                              onPressed: _busy ? null : _pickCover,
                              icon: const Icon(Icons.image_outlined),
                              label: const Text('بارگذاری تصویر جلد'),
                            ),
                            Text(
                              _coverBytes == null ? 'هنوز تصویری انتخاب نشده است' : 'تصویر انتخاب شد: $_fileName',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                        const Divider(height: 28),
                        _sectionTitle('۲. مشخصات واقعی کتاب'),
                        LayoutBuilder(builder: (context, constraints) {
                          final compact = constraints.maxWidth < 650;
                          final cutField = DropdownButtonFormField<String>(
                            value: _cut, isExpanded: true,
                            decoration: const InputDecoration(labelText: 'قطع کتاب', border: OutlineInputBorder()),
                            items: _cuts.entries.map((entry) {
                              final cut = entry.value;
                              return DropdownMenuItem<String>(
                                value: entry.key,
                                child: Text('\${cut.label} (\${cut.width} × \${cut.height} cm)'),
                              );
                            }).toList(),
                            onChanged: (value) { if (value != null) setState(() => _cut = value); },
                          );
                          final spineField = _numberField(
                            label: 'ضخامت واقعی عطف', controller: _spineController, suffix: 'cm',
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            onChanged: (_) => setState(() {}),
                          );
                          final pagesField = _numberField(label: 'تعداد صفحات', controller: _pagesController, suffix: 'صفحه');
                          if (compact) {
                            return Column(children: [
                              cutField, const SizedBox(height: 12), spineField,
                              const SizedBox(height: 12), pagesField,
                            ]);
                          }
                          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Expanded(child: cutField), const SizedBox(width: 12),
                            Expanded(child: spineField), const SizedBox(width: 12),
                            Expanded(child: pagesField),
                          ]);
                        }),
                        const SizedBox(height: 10),
                        Text(
                          'ابعاد انتخاب‌شده: \${_bookWidthCm.toStringAsFixed(1)} × \${_bookHeightCm.toStringAsFixed(1)} سانتی‌متر  |  عطف: \${_spineCm.toStringAsFixed(2)} سانتی‌متر',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'ضخامت عطف مستقیماً به عرض عطف در مدل سه‌بعدی تبدیل می‌شود؛ تعداد صفحات صرفاً مشخصه کتاب است و جایگزین اندازه‌گیری عطف نیست.',
                          style: TextStyle(fontSize: 12),
                        ),
                        const Divider(height: 28),
                        _sectionTitle('۳. سبک و چیدمان موکاپ'),
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment<bool>(value: true, label: Text('واقع‌گرایانه'), icon: Icon(Icons.view_in_ar)),
                            ButtonSegment<bool>(value: false, label: Text('ساده و سبک'), icon: Icon(Icons.layers_outlined)),
                          ],
                          selected: <bool>{_realistic},
                          onSelectionChanged: (value) => setState(() => _realistic = value.first),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<int>(
                          value: _scene,
                          decoration: const InputDecoration(labelText: 'چیدمان', border: OutlineInputBorder()),
                          items: const [
                            DropdownMenuItem(value: 0, child: Text('یک کتاب ایستاده')),
                            DropdownMenuItem(value: 1, child: Text('سه کتاب روی‌هم')),
                            DropdownMenuItem(value: 2, child: Text('ترکیبی؛ سه کتاب روی‌هم و یک ایستاده')),
                          ],
                          onChanged: (value) { if (value != null) setState(() => _scene = value); },
                        ),
                        const Divider(height: 28),
                        _sectionTitle('۴. جهت صحافی و عطف'),
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment<bool>(value: true, label: Text('راست‌چین'), icon: Icon(Icons.format_textdirection_r_to_l)),
                            ButtonSegment<bool>(value: false, label: Text('چپ‌چین'), icon: Icon(Icons.format_textdirection_l_to_r)),
                          ],
                          selected: <bool>{_rtl},
                          onSelectionChanged: (value) => setState(() => _rtl = value.first),
                        ),
                        const Divider(height: 28),
                        _sectionTitle('۵. پس‌زمینه خروجی'),
                        DropdownButtonFormField<int>(
                          value: _background,
                          decoration: const InputDecoration(border: OutlineInputBorder()),
                          items: const [
                            DropdownMenuItem(value: 0, child: Text('شفاف واقعی (PNG Alpha)')),
                            DropdownMenuItem(value: 1, child: Text('کرم استودیویی')),
                            DropdownMenuItem(value: 2, child: Text('سرمه‌ای تیره')),
                            DropdownMenuItem(value: 3, child: Text('سفید')),
                          ],
                          onChanged: (value) { if (value != null) setState(() => _background = value); },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Card(
                  elevation: 0,
                  color: colors.surfaceContainerHighest.withOpacity(0.55),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: [
                      _sectionTitle('۶. پیش‌نمایش موکاپ'),
                      Center(
                        child: FittedBox(
                          fit: BoxFit.contain,
                          child: _coverBytes == null
                              ? Container(
                                  width: 650, height: 470, alignment: Alignment.center,
                                  decoration: BoxDecoration(border: Border.all(color: colors.outlineVariant), borderRadius: BorderRadius.circular(14)),
                                  child: const Column(mainAxisSize: MainAxisSize.min, children: [
                                    Icon(Icons.menu_book_outlined, size: 64),
                                    SizedBox(height: 10),
                                    Text('پس از بارگذاری جلد، پیش‌نمایش ساخته می‌شود'),
                                  ]),
                                )
                              : _mockupCanvas(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _coverBytes == null || _busy ? null : _savePng,
                        icon: _busy
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.save_alt),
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
                  child: Text(
                    'خروجی برای نمایش دیجیتال و اندروید آماده می‌شود. برای پس‌زمینه شفاف، گزینه PNG Alpha را انتخاب کنید.',
                    textAlign: TextAlign.center,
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
