import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'admin_book_mockup_screen.dart';

class AdminBookMockupLayersScreen extends StatefulWidget {
  const AdminBookMockupLayersScreen({
    super.key,
    this.hardcover = false,
  });

  final bool hardcover;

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
      detail: 'تصویر مشترک سطح جلد دو کتاب خوابیده',
      icon: Icons.layers,
    ),
    'stackSpine': (
      title: '۴. عطف کتاب‌های افقی',
      detail: 'تصویر مستقل عطف دو کتاب خوابیده',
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
  static const Map<String, ({String label, double width, double height})> _cuts = {
    'pocket': (label: 'جیبی', width: 11, height: 15),
    'paltoei': (label: 'پالتویی', width: 11.5, height: 21),
    'roqei': (label: 'رقعی', width: 14.5, height: 21.5),
    'vaziri': (label: 'وزیری', width: 16.8, height: 24),
    'kheshti': (label: 'خشتی', width: 20, height: 20),
    'rahli': (label: 'رحلی', width: 21, height: 29.7),
  };
  String _cut = 'roqei';
  double _widthCm = 14.5;
  double _heightCm = 21.5;
  double _spineCm = 1.5;
  double _boardOverhangCm = 0.50;
  double _boardThicknessCm = 0.40;
  double _maxOutputKb = 5120.0;
  final Map<String, double> _imageWidths = {for (final key in _layerInfo.keys) key: 1.0};
  final Map<String, double> _imageHeights = {for (final key in _layerInfo.keys) key: 1.0};
  bool _busy = false;
  ui.Image? _mainCover;
  String? _message;
  String _fileName = 'book_mockup_four_layers';
  bool _rtl = true;

  @override
  void initState() {
    super.initState();
    _loadBundledArtwork();
  }

  Future<ui.Image> _decodeBundledArtwork(String assetPath) async {
    final data = await rootBundle.load(assetPath);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    try {
      final frame = await codec.getNextFrame();
      return frame.image;
    } finally {
      codec.dispose();
    }
  }

  Future<void> _loadBundledArtwork() async {
    ui.Image? cover;
    ui.Image? uprightSpine;
    ui.Image? stackSpine;
    try {
      cover = await _decodeBundledArtwork('on-coner.png');
      uprightSpine = await _decodeBundledArtwork('atf.png');
      stackSpine = await _decodeBundledArtwork('atf.png');
      if (!mounted) {
        cover.dispose();
        uprightSpine.dispose();
        stackSpine.dispose();
        return;
      }
      setState(() {
        _mainCover = cover;
        _images['uprightSpine'] = uprightSpine;
        _images['stackSpine'] = stackSpine;
        _fileName = 'aminbookhouse_mockup';
        _message = 'جلد و عطف نمونه بارگذاری شد؛ می‌توانید هر لایه را جداگانه جایگزین کنید.';
      });
    } catch (error) {
      cover?.dispose();
      uprightSpine?.dispose();
      stackSpine?.dispose();
      if (mounted) {
        setState(() => _message = 'بارگذاری تصاویر نمونه ناموفق بود: $error');
      }
    }
  }

  @override
  void dispose() {
    for (final image in _images.values) {
      image?.dispose();
    }
    _mainCover?.dispose();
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

  Future<void> _pickMainCover() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
      allowMultiple: false,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final bytes = result.files.single.bytes;
    if (bytes == null) {
      setState(() => _message = 'خواندن تصویر جلد ناموفق بود.');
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
      final previous = _mainCover;
      setState(() {
        _mainCover = frame.image;
        _fileName = result.files.single.name.replaceAll(RegExp(r'\.[^.]+$'), '');
        _message = null;
      });
      previous?.dispose();
    } catch (error) {
      if (mounted) setState(() => _message = 'تصویر جلد قابل خواندن نیست: $error');
    }
  }

  void _removeMainCover() {
    final previous = _mainCover;
    setState(() {
      _mainCover = null;
      _message = 'جلد اصلی حذف شد؛ تصاویر مستقل لایه‌ها بدون تغییر باقی ماندند.';
    });
    previous?.dispose();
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
    if ((_mainCover == null && _images.values.every((image) => image == null)) || _busy) return;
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
      Uint8List? outputBytes;
      double usedPixelRatio = 3.0;
      // PNG keeps the transparent background. Reduce rendered pixel dimensions
      // gradually until the requested maximum file size is met.
      while (true) {
        final image = await object.toImage(pixelRatio: usedPixelRatio);
        try {
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          if (data == null) throw StateError('ساخت تصویر PNG ناموفق بود.');
          outputBytes = data.buffer.asUint8List();
        } finally {
          image.dispose();
        }
        if (outputBytes.lengthInBytes <= _maxOutputKb * 1024 ||
            usedPixelRatio <= 0.5) {
          break;
        }
        usedPixelRatio = (usedPixelRatio - 0.25).clamp(0.5, 3.0).toDouble();
      }
      if (outputBytes == null) throw StateError('ساخت تصویر PNG ناموفق بود.');
      await FileSaver.instance.saveFile(
        name: _fileName + '_four_layers',
        bytes: outputBytes,
        fileExtension: 'png',
        mimeType: MimeType.png,
      );
      final actualKb = outputBytes.lengthInBytes / 1024;
      final sizeMessage = outputBytes.lengthInBytes <= _maxOutputKb * 1024
          ? 'حجم خروجی: ${actualKb.toStringAsFixed(0)} KB'
          : 'حداقل حجم ممکن با حفظ PNG شفاف: ${actualKb.toStringAsFixed(0)} KB؛ از سقف درخواستی بیشتر است.';
      if (mounted) setState(() => _message =
          'خروجی PNG چهارلایه ذخیره شد. $sizeMessage'
          ' وضوح رندر: ${(usedPixelRatio * 100).round()}٪');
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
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
            if (image != null) ...[
              const SizedBox(height: 8),
              _scaleControl(label: 'عرض تصویر', value: _imageWidths[key]!, onChanged: (value) => setState(() => _imageWidths[key] = value)),
              _scaleControl(label: 'ارتفاع تصویر', value: _imageHeights[key]!, onChanged: (value) => setState(() => _imageHeights[key] = value)),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _busy ? null : () => setState(() { _imageWidths[key] = 1.0; _imageHeights[key] = 1.0; }),
                  icon: const Icon(Icons.restart_alt, size: 18),
                  label: const Text('بازنشانی اندازه تصویر'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _dimensionControl({
    required String label,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
  }) {
    return Row(children: [
      SizedBox(width: 112, child: Text(label)),
      Expanded(child: Slider(
        value: value,
        min: min,
        max: max,
        divisions: divisions,
        label: '${value.toStringAsFixed(2)} cm',
        onChanged: _busy ? null : onChanged,
      )),
      SizedBox(width: 58, child: Text(
        '${value.toStringAsFixed(2)} cm',
        textAlign: TextAlign.end,
      )),
    ]);
  }

  Widget _scaleControl({required String label, required double value, required ValueChanged<double> onChanged}) {
    return Row(children: [
      SizedBox(width: 92, child: Text(label)),
      Expanded(child: Slider(value: value, min: 0.25, max: 2.0, divisions: 70, label: '${(value * 100).round()}٪', onChanged: _busy ? null : onChanged)),
      SizedBox(width: 48, child: Text('${(value * 100).round()}٪', textAlign: TextAlign.end)),
    ]);
  }

  Widget _buildSettingsCard() {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'چهار تصویر مستقل؛ یک صحنهٔ ثابت',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'ابتدا می‌توانید فقط یک جلد اصلی بارگذاری کنید تا روی جلد کتاب عمودی و دو کتاب افقی نمایش داده شود. '
              'در صورت نیاز، چهار لایهٔ مستقلِ روی جلد و عطف را جداگانه بارگذاری کنید؛ '
              'تصاویر مستقل فقط سطح مربوط به خود را جایگزین می‌کنند.',
            ),
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('راست‌صحافی'),
                    icon: Icon(Icons.format_textdirection_r_to_l)),
                ButtonSegment(value: false, label: Text('چپ‌صحافی'),
                    icon: Icon(Icons.format_textdirection_l_to_r)),
              ],
              selected: <bool>{_rtl},
              onSelectionChanged: (value) => setState(() => _rtl = value.first),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: _cut,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'قطع استاندارد کتاب',
                border: OutlineInputBorder(),
              ),
              items: _cuts.entries.map((entry) => DropdownMenuItem(
                value: entry.key,
                child: Text(
                  '${entry.value.label}  (${entry.value.width} × ${entry.value.height} سانتی‌متر)',
                ),
              )).toList(),
              onChanged: _busy ? null : (value) {
                if (value == null) return;
                setState(() {
                  _cut = value;
                  _widthCm = _cuts[value]!.width;
                  _heightCm = _cuts[value]!.height;
                });
              },
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'ابعاد انتخاب‌شده: ${_widthCm.toStringAsFixed(1)} × ${_heightCm.toStringAsFixed(1)} سانتی‌متر',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            Row(
              children: [
                const SizedBox(width: 112, child: Text('ضخامت عطف')),
                Expanded(
                  child: Slider(
                    value: _spineCm,
                    min: 0.3,
                    max: 5.0,
                    divisions: 47,
                    label: '${_spineCm.toStringAsFixed(1)} cm',
                    onChanged: _busy ? null :
                        (value) => setState(() => _spineCm = value),
                  ),
                ),
                SizedBox(
                  width: 52,
                  child: Text('${_spineCm.toStringAsFixed(1)} cm',
                      textAlign: TextAlign.end),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _busy ? null :
                    () => setState(() => _spineCm = 1.5),
                icon: const Icon(Icons.restart_alt, size: 18),
                label: const Text('بازنشانی ضخامت عطف'),
              ),
            ),
            if (widget.hardcover) ...[
              const Divider(height: 20),
              const Text('ساختار جلد سخت',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              _dimensionControl(
                label: 'بیرون‌زدگی تخته',
                value: _boardOverhangCm,
                min: 0.1,
                max: 0.8,
                divisions: 14,
                onChanged: (v) => setState(() => _boardOverhangCm = v),
              ),
              _dimensionControl(
                label: 'ضخامت تخته جلد',
                value: _boardThicknessCm,
                min: 0.1,
                max: 0.8,
                divisions: 14,
                onChanged: (v) => setState(() => _boardThicknessCm = v),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _busy ? null : () => setState(() {
                    _boardOverhangCm = 0.50;
                    _boardThicknessCm = 0.40;
                  }),
                  icon: const Icon(Icons.restart_alt, size: 18),
                  label: const Text('بازنشانی ابعاد تخته جلد'),
                ),
              ),
            ],
            const Divider(height: 20),
            Row(
              children: [
                Container(
                  width: 54,
                  height: 68,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _mainCover == null
                      ? const Icon(Icons.menu_book_outlined, size: 30)
                      : RawImage(image: _mainCover, fit: BoxFit.cover),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('جلد اصلی مشترک',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      Text(
                        _mainCover == null
                            ? 'یک جلد بارگذاری کنید تا روی جلد کتاب عمودی و هر دو کتاب افقی نمایش داده شود.'
                            : 'جلد اصلی بارگذاری شده؛ لایه‌های مستقل در صورت انتخاب، جایگزین آن می‌شوند.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _pickMainCover,
                  icon: const Icon(Icons.upload_file),
                  label: const Text('انتخاب جلد'),
                ),
                if (_mainCover != null)
                  IconButton(
                    tooltip: 'حذف جلد اصلی',
                    onPressed: _busy ? null : _removeMainCover,
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
            const Divider(height: 20),
            for (final key in _layerInfo.keys) _layerCard(key),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewCard() {
    final hasAnyImage = _mainCover != null || _images.values.any((image) => image != null);
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(widget.hardcover ? 'پیش‌نمایش چهارلایه جلد سخت' : 'پیش‌نمایش چهارلایه',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(
              widget.hardcover
                  ? 'چهار کتاب با تخته‌های جلد سخت، بیرون‌زدگی و ضخامت قابل تنظیم؛ تصاویر چهار سطح مستقل باقی می‌مانند.'
                  : 'دو کتاب افقی روی هم و یک کتاب عمودی روی آن‌ها؛ سطوح جلد و عطف از چهار تصویر مستقل تغذیه می‌شوند.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: RepaintBoundary(
                    key: _previewKey,
                    child: CustomPaint(
                      size: const Size(720, 500),
                      painter: FourLayerBookMockupPainter(
                        uprightCover: _images['uprightCover'] ?? _mainCover,
                        uprightSpine: _images['uprightSpine'],
                        stackCover: _images['stackCover'] ?? _mainCover,
                        stackSpine: _images['stackSpine'],
                        uprightCoverScaleX: _imageWidths['uprightCover']!,
                        uprightCoverScaleY: _imageHeights['uprightCover']!,
                        uprightSpineScaleX: _imageWidths['uprightSpine']!,
                        uprightSpineScaleY: _imageHeights['uprightSpine']!,
                        stackCoverScaleX: _imageWidths['stackCover']!,
                        stackCoverScaleY: _imageHeights['stackCover']!,
                        stackSpineScaleX: _imageWidths['stackSpine']!,
                        stackSpineScaleY: _imageHeights['stackSpine']!,
                        rtl: _rtl,
                        widthCm: _widthCm,
                        heightCm: _heightCm,
                        spineCm: _spineCm,
                        hardcover: widget.hardcover,
                        boardOverhangCm: _boardOverhangCm,
                        boardThicknessCm: _boardThicknessCm,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                const SizedBox(width: 112,
                    child: Text('حداکثر حجم خروجی')),
                Expanded(
                  child: Slider(
                    value: _maxOutputKb,
                    min: 100,
                    max: 20000,
                    divisions: 199,
                    label: '${_maxOutputKb.round()} KB',
                    onChanged: _busy ? null :
                        (value) => setState(() => _maxOutputKb = value),
                  ),
                ),
                SizedBox(width: 52,
                    child: Text('${_maxOutputKb.round()} KB',
                        textAlign: TextAlign.end)),
              ],
            ),
            const Text(
              'در صورت نیاز، وضوح تصویر برای نزدیک‌شدن به سقف حجم کاهش می‌یابد؛ '
              'زمینه شفاف PNG حفظ می‌شود.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            FilledButton.icon(
              onPressed: !hasAnyImage || _busy ? null : _savePng,
              icon: _busy
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save_alt),
              label: Text(_busy ? 'در حال ساخت PNG...' :
                  'ذخیره خروجی PNG با زمینه شفاف'),
            ),
            if (_message != null) ...[
              const SizedBox(height: 8),
              SelectableText(_message!, textAlign: TextAlign.center),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.hardcover ? 'کارگاه موکاپ چهارلایه جلد سخت' : 'کارگاه موکاپ چهارلایه شومیز'),
        centerTitle: true,
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            if (wide) {
              // Desktop: fit the complete settings panel into the available
              // window height. The preview stays beside it at full size.
              // This avoids nested scrolling on both paperback and hardcover.
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1400),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: LayoutBuilder(
                      builder: (context, desktopConstraints) {
                        final previewWidth = (desktopConstraints.maxWidth * 0.42)
                            .clamp(360.0, 470.0)
                            .toDouble();
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: LayoutBuilder(
                                builder: (context, settingsConstraints) {
                                  return ClipRect(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.topCenter,
                                      child: SizedBox(
                                        width: settingsConstraints.maxWidth,
                                        child: _buildSettingsCard(),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: previewWidth,
                              child: _buildPreviewCard(),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              );
            }

            // Narrow windows/tablets: keep the preview pinned above the
            // independently scrolling settings area.
            final previewHeight =
                (constraints.maxHeight * 0.48).clamp(340.0, 430.0).toDouble();
            return Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  SizedBox(
                    height: previewHeight,
                    width: double.infinity,
                    child: _buildPreviewCard(),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: SingleChildScrollView(
                      child: _buildSettingsCard(),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

