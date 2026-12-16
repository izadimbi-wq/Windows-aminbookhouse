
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
  bool _realistic = true;
  bool _busy = false;

  double _thickness = 0.16;
  int _scene = 2;
  int _background = 0;

  String? _message;

  Future<void> _pickCover() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const [
        'png',
        'jpg',
        'jpeg',
        'webp',
      ],
      withData: true,
    );

    if (result == null || result.files.isEmpty) return;

    final file = result.files.single;

    if (file.bytes == null) {
      setState(() {
        _message = 'خواندن تصویر انتخاب‌شده ناموفق بود.';
      });
      return;
    }

    setState(() {
      _coverBytes = file.bytes;
      _fileName =
          file.name.replaceAll(RegExp(r'\.[^.]+$'), '');
      _message = null;
    });
  }

  Color get _backgroundColor {
    switch (_background) {
      case 1:
        return const Color(0xFFE8E0D4);
      case 2:
        return const Color(0xFF263445);
      case 3:
        return Colors.white;
      default:
        return Colors.transparent;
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
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _realistic
              ? const [
                  Color(0xFF171717),
                  Color(0xFF777777),
                  Color(0xFF202020),
                ]
              : const [
                  Color(0xFF555555),
                  Color(0xFF777777),
                ],
        ),
      ),
    );

    final cover = ClipRRect(
      borderRadius: BorderRadius.circular(
        _realistic ? 3 : 0,
      ),
      child: Image.memory(
        _coverBytes!,
        width: width,
        height: height,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.high,
      ),
    );

    return Row(
      textDirection:
          _rtl ? TextDirection.rtl : TextDirection.ltr,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_rtl) spine,
        cover,
        if (!_rtl) spine,
      ],
    );
  }

  Widget _standingBook() {
    return Transform(
      alignment:
          _rtl ? Alignment.centerRight : Alignment.centerLeft,
      transform: Matrix4.identity()
        ..setEntry(
          3,
          2,
          _realistic ? 0.0015 : 0.0005,
        )
        ..rotateY(_rtl ? -0.10 : 0.10)
        ..rotateZ(_realistic ? -0.025 : 0),
      child: Container(
        decoration: BoxDecoration(
          boxShadow: _realistic
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.30),
                    blurRadius: 20,
                    offset: const Offset(10, 14),
                  ),
                ]
              : null,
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
              angle: _realistic
                  ? (index.isEven ? -0.025 : 0.018)
                  : 0,
              child: Container(
                decoration: BoxDecoration(
                  boxShadow: _realistic
                      ? [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.22),
                            blurRadius: 10,
                            offset: const Offset(5, 7),
                          ),
                        ]
                      : null,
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
    final color = _backgroundColor;

    return RepaintBoundary(
      key: _previewKey,
      child: Container(
        width: 650,
        height: 470,
        decoration: BoxDecoration(
          color: _background == 0 ? null : color,
          gradient: _realistic && _background != 0
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    color,
                    Color.lerp(
                      color,
                      Colors.black,
                      0.12,
                    )!,
                  ],
                )
              : null,
        ),
        child: Stack(
          children: [
            if (_realistic && _background != 0)
              Positioned(
                left: 55,
                right: 55,
                bottom: 25,
                child: Container(
                  height: 2,
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.16),
                        blurRadius: 18,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                ),
              ),

            // Scene 1: three horizontal books stacked together.
            if (_scene == 1)
              Positioned(
                left: 150,
                bottom: 35,
                child: Transform.scale(
                  scale: _realistic ? 1.12 : 1.05,
                  alignment: Alignment.bottomCenter,
                  child: _stackedBooks(),
                ),
              ),

            // Scene 0: one upright book on its own.
            if (_scene == 0)
              Positioned(
                right: 225,
                bottom: 40,
                child: _standingBook(),
              ),

            // Scene 2: the upright book is placed ON TOP OF the
            // three horizontal books, not beside them.
            if (_scene == 2) ...[
              Positioned(
                left: 145,
                bottom: 28,
                child: Transform.scale(
                  scale: _realistic ? 1.18 : 1.10,
                  alignment: Alignment.bottomCenter,
                  child: _stackedBooks(),
                ),
              ),
              Positioned(
                left: 236,
                bottom: 188,
                child: _standingBook(),
              ),
            ],

            if (!_realistic)
              Positioned(
                left: 18,
                top: 18,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.88),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'BOOK MOCKUP',
                    style: TextStyle(
                      color: Colors.black87,
                      fontSize: 10,
                      letterSpacing: 1.4,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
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

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.bold,
        ),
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
                        _sectionTitle('۱. انتخاب تصویر جلد'),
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

                        _sectionTitle('۲. انتخاب سبک موکاپ'),

                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment<bool>(
                              value: true,
                              label: Text('واقع‌گرایانه'),
                              icon: Icon(Icons.view_in_ar),
                            ),
                            ButtonSegment<bool>(
                              value: false,
                              label: Text('ساده و سبک'),
                              icon: Icon(Icons.layers_outlined),
                            ),
                          ],
                          selected: <bool>{_realistic},
                          onSelectionChanged: (value) {
                            setState(() {
                              _realistic = value.first;
                            });
                          },
                        ),

                        const SizedBox(height: 18),

                        _sectionTitle('۳. چیدمان کتاب'),

                        DropdownButtonFormField<int>(
                          value: _scene,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 0,
                              child: Text('یک کتاب ایستاده'),
                            ),
                            DropdownMenuItem(
                              value: 1,
                              child: Text('کتاب‌های روی‌هم'),
                            ),
                            DropdownMenuItem(
                              value: 2,
                              child: Text(
                                'ترکیبی؛ ایستاده و روی‌هم',
                              ),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _scene = value;
                              });
                            }
                          },
                        ),

                        const Divider(height: 28),

                        _sectionTitle('۴. تنظیمات عطف'),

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

                        const Divider(height: 28),

                        _sectionTitle('۵. پس‌زمینه خروجی'),

                        DropdownButtonFormField<int>(
                          value: _background,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 0,
                              child: Text('شفاف'),
                            ),
                            DropdownMenuItem(
                              value: 1,
                              child: Text('کرم استودیویی'),
                            ),
                            DropdownMenuItem(
                              value: 2,
                              child: Text('سرمه‌ای تیره'),
                            ),
                            DropdownMenuItem(
                              value: 3,
                              child: Text('سفید'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _background = value;
                              });
                            }
                          },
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
                        _sectionTitle('۶. پیش‌نمایش موکاپ'),

                        Center(
                          child: FittedBox(
                            fit: BoxFit.contain,
                            child: _coverBytes == null
                                ? Container(
                                    width: 650,
                                    height: 470,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                        color: colors.outlineVariant,
                                      ),
                                      borderRadius:
                                          BorderRadius.circular(14),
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
                                : 'ذخیره خروجی PNG',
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
                    'انتخاب سبک، چیدمان و پس‌زمینه در خروجی PNG اعمال می‌شود. برای پس‌زمینه شفاف، گزینه شفاف را انتخاب کنید.',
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
