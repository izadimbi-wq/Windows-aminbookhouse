
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

class AdminBookMockupScreen extends StatefulWidget {
  const AdminBookMockupScreen({super.key});

  @override
  State<AdminBookMockupScreen> createState() =>
      _AdminBookMockupScreenState();
}

class _AdminBookMockupScreenState
    extends State<AdminBookMockupScreen> {
  final GlobalKey _previewKey = GlobalKey();

  Uint8List? _coverBytes;
  String _fileName = 'book_mockup';

  bool _rtl = true;
  double _thickness = 0.16;
  bool _busy = false;
  String? _message;

  Future<void> _pickCover() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) return;

    final file = result.files.single;

    if (file.bytes == null) {
      if (mounted) {
        setState(() {
          _message = 'خواندن تصویر انتخاب‌شده ناموفق بود.';
        });
      }
      return;
    }

    setState(() {
      _coverBytes = file.bytes;
      _fileName =
          file.name.replaceAll(RegExp(r'\.[^.]+$'), '');
      _message = null;
    });
  }

  Future<void> _savePng() async {
    if (_coverBytes == null || _busy) return;

    setState(() {
      _busy = true;
      _message = null;
    });

    try {
      await WidgetsBinding.instance.endOfFrame;

      final renderObject =
          _previewKey.currentContext?.findRenderObject();

      if (renderObject is! RenderRepaintBoundary) {
        throw StateError('پیش‌نمایش آماده نیست.');
      }

      final image = await renderObject.toImage(
        pixelRatio: 3,
      );

      try {
        final data = await image.toByteData(
          format: ui.ImageByteFormat.png,
        );

        if (data == null) {
          throw StateError('ساخت تصویر PNG ناموفق بود.');
        }

        await FileSaver.instance.saveFile(
          name: '${_fileName}_mockup',
          bytes: data.buffer.asUint8List(),
          fileExtension: 'png',
          mimeType: MimeType.png,
        );
      } finally {
        image.dispose();
      }

      if (mounted) {
        setState(() {
          _message = 'فایل PNG موکاپ ذخیره شد.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _message = 'ذخیره‌سازی ناموفق بود: $error';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Widget _bookFace({
    required double width,
    required double height,
  }) {
    final spineWidth = 18 + (_thickness * 38);

    final spine = Container(
      width: spineWidth,
      height: height,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF171717),
            Color(0xFF666666),
            Color(0xFF202020),
          ],
        ),
      ),
    );

    final cover = Image.memory(
      _coverBytes!,
      width: width,
      height: height,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.high,
    );

    return Row(
      textDirection:
          _rtl ? TextDirection.rtl : TextDirection.ltr,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_rtl) spine,
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: cover,
        ),
        if (!_rtl) spine,
      ],
    );
  }

  Widget _standingBook() {
    return Transform(
      alignment:
          _rtl ? Alignment.centerRight : Alignment.centerLeft,
      transform: Matrix4.identity()
        ..setEntry(3, 2, 0.0012)
        ..rotateY(_rtl ? -0.10 : 0.10)
        ..rotateZ(-0.025),
      child: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.28),
              blurRadius: 18,
              offset: const Offset(10, 13),
            ),
          ],
        ),
        child: _bookFace(
          width: 178,
          height: 255,
        ),
      ),
    );
  }

  Widget _stackedBooks() {
    return SizedBox(
      width: 245,
      height: 190,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: List.generate(
          3,
          (index) => Positioned(
            bottom: index * 42.0,
            child: Transform.rotate(
              angle: index.isEven ? -0.025 : 0.018,
              child: Container(
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.20),
                      blurRadius: 9,
                      offset: const Offset(5, 6),
                    ),
                  ],
                ),
                child: _bookFace(
                  width: 215,
                  height: 92,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _mockupCanvas() {
    return RepaintBoundary(
      key: _previewKey,
      child: SizedBox(
        width: 650,
        height: 470,
        child: Stack(
          children: [
            Positioned(
              left: 20,
              bottom: 28,
              child: Transform.scale(
                scale: 0.88,
                alignment: Alignment.bottomLeft,
                child: _stackedBooks(),
              ),
            ),
            Positioned(
              right: 68,
              bottom: 40,
              child: _standingBook(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyPreview(Color borderColor) {
    return Container(
      width: 650,
      height: 470,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.menu_book_outlined,
            size: 64,
          ),
          SizedBox(height: 10),
          Text(
            'پس از بارگذاری جلد، پیش‌نمایش ساخته می‌شود',
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('ساخت موکاپ سه‌بعدی جلد کتاب'),
        centerTitle: true,
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 1120,
            ),
            child: ListView(
              padding: const EdgeInsets.all(22),
              children: [
                Card(
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '۱. انتخاب تصویر جلد',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          crossAxisAlignment:
                              WrapCrossAlignment.center,
                          children: [
                            FilledButton.icon(
                              onPressed:
                                  _busy ? null : _pickCover,
                              icon: const Icon(
                                Icons.image_outlined,
                              ),
                              label: const Text(
                                'بارگذاری تصویر جلد',
                              ),
                            ),
                            Text(
                              _coverBytes == null
                                  ? 'هنوز تصویری انتخاب نشده است'
                                  : 'تصویر انتخاب شد: $_fileName',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                        const Divider(height: 28),
                        const Text(
                          '۲. تنظیمات عطف',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment<bool>(
                              value: true,
                              label: Text('راست‌چین'),
                              icon: Icon(
                                Icons.format_textdirection_r_to_l,
                              ),
                            ),
                            ButtonSegment<bool>(
                              value: false,
                              label: Text('چپ‌چین'),
                              icon: Icon(
                                Icons.format_textdirection_l_to_r,
                              ),
                            ),
                          ],
                          selected: <bool>{_rtl},
                          onSelectionChanged: (value) {
                            setState(() {
                              _rtl = value.first;
                            });
                          },
                        ),
                        Row(
                          children: [
                            const Text('ضخامت عطف'),
                            Expanded(
                              child: Slider(
                                value: _thickness,
                                min: 0,
                                max: 1,
                                divisions: 20,
                                label:
                                    '${(_thickness * 100).round()}%',
                                onChanged: (value) {
                                  setState(() {
                                    _thickness = value;
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Card(
                  elevation: 0,
                  color: colors.surfaceContainerHighest
                      .withOpacity(0.55),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Text(
                          '۳. پیش‌نمایش موکاپ',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: FittedBox(
                            fit: BoxFit.contain,
                            child: _coverBytes == null
                                ? _emptyPreview(
                                    colors.outlineVariant,
                                  )
                                : _mockupCanvas(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed:
                              _coverBytes == null || _busy
                                  ? null
                                  : _savePng,
                          icon: _busy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child:
                                      CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.save_alt),
                          label: Text(
                            _busy
                                ? 'در حال ساخت PNG...'
                                : 'ذخیره خروجی PNG شفاف',
                          ),
                        ),
                        if (_message != null) ...[
                          const SizedBox(height: 12),
                          SelectableText(
                            _message!,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    'خروجی PNG از پیش‌نمایش موکاپ با پس‌زمینه شفاف ساخته می‌شود. برای نتیجه بهتر، تصویر جلد باکیفیت و نسبت عمودی مناسب انتخاب کنید.',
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
