
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';


class _BookTopClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(size.width * 0.04, size.height * 0.12)
      ..lineTo(size.width, 0)
      ..lineTo(size.width * 0.96, size.height * 0.88)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _PerspectiveBookCoverPainter extends CustomPainter {
  const _PerspectiveBookCoverPainter({
    required this.image,
    required this.realistic,
  });

  final ui.Image image;
  final bool realistic;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final points = <Offset>[
      Offset(w * 0.04, h * 0.12),
      Offset(w, 0),
      Offset(w * 0.96, h * 0.88),
      Offset(0, h),
    ];
    final path = Path()
      ..moveTo(points[0].dx, points[0].dy)
      ..lineTo(points[1].dx, points[1].dy)
      ..lineTo(points[2].dx, points[2].dy)
      ..lineTo(points[3].dx, points[3].dy)
      ..close();

    if (realistic) {
      canvas.drawShadow(path, const Color(0x99000000), 7, true);
    }

    final vertices = ui.Vertices(
      ui.VertexMode.triangles,
      points,
      textureCoordinates: <Offset>[
        const Offset(0, 0),
        Offset(image.width.toDouble(), 0),
        Offset(image.width.toDouble(), image.height.toDouble()),
        Offset(0, image.height.toDouble()),
      ],
      indices: const <int>[0, 1, 2, 0, 2, 3],
    );
    final paint = Paint()
      ..isAntiAlias = true
      ..filterQuality = FilterQuality.high
      ..shader = ImageShader(
        image,
        TileMode.clamp,
        TileMode.clamp,
        Matrix4.identity().storage,
      );
    canvas.drawVertices(vertices, BlendMode.srcOver, paint);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = realistic ? 1.2 : 0.7
        ..color = realistic ? const Color(0xAA171717) : Colors.black54,
    );
  }

  @override
  bool shouldRepaint(covariant _PerspectiveBookCoverPainter oldDelegate) =>
      oldDelegate.image != image || oldDelegate.realistic != realistic;
}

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
  ui.Image? _coverImage;
  String _fileName = 'book_mockup';

  bool _rtl = true;
  bool _realistic = true;
  bool _busy = false;

  final TextEditingController _spineController = TextEditingController(text: '1.5');
  final TextEditingController _widthController = TextEditingController(text: '14.5');
  final TextEditingController _heightController = TextEditingController(text: '21.5');
  String _bookFormat = 'رقعی';
  double _thicknessCm = 1.5;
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

    final codec = await ui.instantiateImageCodec(file.bytes!);
    final frame = await codec.getNextFrame();
    codec.dispose();
    if (!mounted) {
      frame.image.dispose();
      return;
    }
    final oldImage = _coverImage;
    setState(() {
      _coverImage = frame.image;
      _coverBytes = file.bytes;
      _fileName = file.name.replaceAll(RegExp(r'[.][^.]*$'), '');
      _message = null;
    });
    oldImage?.dispose();
  }

  double get _bookWidthCm => double.tryParse(_widthController.text.replaceAll(',', '.')) ?? 14.5;
  double get _bookHeightCm => double.tryParse(_heightController.text.replaceAll(',', '.')) ?? 21.5;

  void _selectFormat(String? format) {
    if (format == null) return;
    const sizes = <String, List<double>>{'جیبی':[11,15], 'پالتویی':[11.5,21], 'رقعی':[14.5,21.5], 'وزیری':[16.8,24]};
    setState(() { _bookFormat = format; if (format != 'سفارشی') { _widthController.text = sizes[format]![0].toString(); _heightController.text = sizes[format]![1].toString(); } });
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
    final pixelsPerCm = height / _bookHeightCm.clamp(1.0, 60.0);
    final spineWidth = (_thicknessCm * pixelsPerCm).clamp(3.0, height * 0.45);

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
        fit: BoxFit.contain,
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
          width: 178 * (_bookWidthCm / 14.5),
          height: 255 * (_bookHeightCm / 21.5),
        ),
      ),
    );
  }

  Widget _stackedBooks() {
    // A horizontal book is rendered as a perspective-compressed top cover
    // over a visible page block. This avoids squeezing the portrait artwork
    // into a thin strip, which was the main source of the old flat appearance.
    final double bookW = (250 * (_bookWidthCm / 14.5)).clamp(190.0, 310.0).toDouble();
    final double bookH = (300 * (_bookHeightCm / 21.5)).clamp(220.0, 390.0).toDouble();
    final double projectedH = (bookH * 0.34).clamp(78.0, 132.0).toDouble();
    final double depth = (bookW * 0.075).clamp(14.0, 24.0).toDouble();

    Widget oneBook(int index) {
      final angle = _realistic ? (index.isEven ? -0.018 : 0.014) : 0.0;
      return Positioned(
        left: 10.0 + (index.isOdd ? 5.0 : 0.0),
        bottom: index.toDouble() * (depth + 27),
        child: Transform.rotate(
          angle: angle,
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            width: bookW + 22,
            height: projectedH + depth + 10,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 5,
                  right: 0,
                  bottom: 0,
                  height: depth + 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8DFC9),
                      border: Border.all(
                        color: const Color(0xFFB8AA91),
                        width: 0.7,
                      ),
                      boxShadow: _realistic
                          ? [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.22),
                                blurRadius: 9,
                                offset: const Offset(4, 6),
                              ),
                            ]
                          : null,
                    ),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Container(
                          height: 1,
                          color: const Color(0xFFB7A98F).withOpacity(0.7),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 10,
                  bottom: depth + 3,
                  height: projectedH,
                  child: ClipPath(
                    clipper: _BookTopClipper(),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFF292929),
                        boxShadow: _realistic
                            ? [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.28),
                                  blurRadius: 8,
                                  offset: const Offset(3, 5),
                                ),
                              ]
                            : null,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: CustomPaint(
                          painter: _PerspectiveBookCoverPainter(
                            image: _coverImage!,
                            realistic: _realistic,
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_realistic)
                  Positioned(
                    left: 9,
                    right: 18,
                    bottom: depth + 4,
                    height: 3,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withOpacity(0.55),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: bookW + 42,
      height: (projectedH + depth + 10) + 2 * (depth + 27),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: List.generate(3, oneBook),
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
                bottom: 255,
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
        pixelRatio: 3.0,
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
  void dispose() {
    _coverImage?.dispose();
    _spineController.dispose();
    _widthController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Cover Mockup'),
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

                        _sectionTitle('۴. ابعاد واقعی و ضخامت عطف'),
                        DropdownButtonFormField<String>(value: _bookFormat, decoration: const InputDecoration(labelText: 'قطع کتاب', border: OutlineInputBorder()), items: const ['جیبی','پالتویی','رقعی','وزیری','سفارشی'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: _selectFormat),
                        const SizedBox(height: 12),
                        Row(children: [Expanded(child: TextField(controller: _widthController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'عرض جلد (cm)', border: OutlineInputBorder()), onChanged: (_) => setState(() {}))), const SizedBox(width: 10), Expanded(child: TextField(controller: _heightController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'ارتفاع جلد (cm)', border: OutlineInputBorder()), onChanged: (_) => setState(() {})))]),
                        const SizedBox(height: 12),
                        TextField(controller: _spineController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'ضخامت عطف (سانتی‌متر)', helperText: 'مقدار واردشده مستقیماً در محاسبه عرض عطف استفاده می‌شود.', border: OutlineInputBorder()), onChanged: (v) { final n = double.tryParse(v.replaceAll(',', '.')); if (n != null && n >= 0.1 && n <= 10) setState(() => _thicknessCm = n); }),
                        const SizedBox(height: 12),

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

                        Text('عطف اعمال‌شده: ${_thicknessCm.toStringAsFixed(2)} سانتی‌متر'),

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
), '');
      _message = null;
    });
  }

  double get _bookWidthCm => double.tryParse(_widthController.text.replaceAll(',', '.')) ?? 14.5;
  double get _bookHeightCm => double.tryParse(_heightController.text.replaceAll(',', '.')) ?? 21.5;

  void _selectFormat(String? format) {
    if (format == null) return;
    const sizes = <String, List<double>>{'جیبی':[11,15], 'پالتویی':[11.5,21], 'رقعی':[14.5,21.5], 'وزیری':[16.8,24]};
    setState(() { _bookFormat = format; if (format != 'سفارشی') { _widthController.text = sizes[format]![0].toString(); _heightController.text = sizes[format]![1].toString(); } });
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
    final pixelsPerCm = height / _bookHeightCm.clamp(1.0, 60.0);
    final spineWidth = (_thicknessCm * pixelsPerCm).clamp(3.0, height * 0.45);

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
        fit: BoxFit.contain,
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
          width: 178 * (_bookWidthCm / 14.5),
          height: 255 * (_bookHeightCm / 21.5),
        ),
      ),
    );
  }

  Widget _stackedBooks() {
    // A horizontal book is rendered as a perspective-compressed top cover
    // over a visible page block. This avoids squeezing the portrait artwork
    // into a thin strip, which was the main source of the old flat appearance.
    final double bookW = (250 * (_bookWidthCm / 14.5)).clamp(190.0, 310.0).toDouble();
    final double bookH = (300 * (_bookHeightCm / 21.5)).clamp(220.0, 390.0).toDouble();
    final double projectedH = (bookH * 0.34).clamp(78.0, 132.0).toDouble();
    final double depth = (bookW * 0.075).clamp(14.0, 24.0).toDouble();

    Widget oneBook(int index) {
      final angle = _realistic ? (index.isEven ? -0.018 : 0.014) : 0.0;
      return Positioned(
        left: 10.0 + (index.isOdd ? 5.0 : 0.0),
        bottom: index.toDouble() * (depth + 27),
        child: Transform.rotate(
          angle: angle,
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            width: bookW + 22,
            height: projectedH + depth + 10,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 5,
                  right: 0,
                  bottom: 0,
                  height: depth + 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8DFC9),
                      border: Border.all(
                        color: const Color(0xFFB8AA91),
                        width: 0.7,
                      ),
                      boxShadow: _realistic
                          ? [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.22),
                                blurRadius: 9,
                                offset: const Offset(4, 6),
                              ),
                            ]
                          : null,
                    ),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Container(
                          height: 1,
                          color: const Color(0xFFB7A98F).withOpacity(0.7),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 10,
                  bottom: depth + 3,
                  height: projectedH,
                  child: ClipPath(
                    clipper: _BookTopClipper(),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFF292929),
                        boxShadow: _realistic
                            ? [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.28),
                                  blurRadius: 8,
                                  offset: const Offset(3, 5),
                                ),
                              ]
                            : null,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: Image.memory(
                          _coverBytes!,
                          fit: BoxFit.cover,
                          alignment: Alignment.center,
                          filterQuality: FilterQuality.high,
                        ),
                      ),
                    ),
                  ),
                ),
                if (_realistic)
                  Positioned(
                    left: 9,
                    right: 18,
                    bottom: depth + 4,
                    height: 3,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withOpacity(0.55),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: bookW + 42,
      height: (projectedH + depth + 10) + 2 * (depth + 27),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: List.generate(3, oneBook),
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
                bottom: 285,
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
        pixelRatio: 3.0,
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
  void dispose() { _spineController.dispose(); _widthController.dispose(); _heightController.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Cover Mockup'),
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

                        _sectionTitle('۴. ابعاد واقعی و ضخامت عطف'),
                        DropdownButtonFormField<String>(value: _bookFormat, decoration: const InputDecoration(labelText: 'قطع کتاب', border: OutlineInputBorder()), items: const ['جیبی','پالتویی','رقعی','وزیری','سفارشی'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: _selectFormat),
                        const SizedBox(height: 12),
                        Row(children: [Expanded(child: TextField(controller: _widthController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'عرض جلد (cm)', border: OutlineInputBorder()), onChanged: (_) => setState(() {}))), const SizedBox(width: 10), Expanded(child: TextField(controller: _heightController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'ارتفاع جلد (cm)', border: OutlineInputBorder()), onChanged: (_) => setState(() {})))]),
                        const SizedBox(height: 12),
                        TextField(controller: _spineController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'ضخامت عطف (سانتی‌متر)', helperText: 'مقدار واردشده مستقیماً در محاسبه عرض عطف استفاده می‌شود.', border: OutlineInputBorder()), onChanged: (v) { final n = double.tryParse(v.replaceAll(',', '.')); if (n != null && n >= 0.1 && n <= 10) setState(() => _thicknessCm = n); }),
                        const SizedBox(height: 12),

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

                        Text('عطف اعمال‌شده: ${_thicknessCm.toStringAsFixed(2)} سانتی‌متر'),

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
), '');
      _message = null;
    });
    oldImage?.dispose();
  }

  double get _bookWidthCm => double.tryParse(_widthController.text.replaceAll(',', '.')) ?? 14.5;
  double get _bookHeightCm => double.tryParse(_heightController.text.replaceAll(',', '.')) ?? 21.5;

  void _selectFormat(String? format) {
    if (format == null) return;
    const sizes = <String, List<double>>{'جیبی':[11,15], 'پالتویی':[11.5,21], 'رقعی':[14.5,21.5], 'وزیری':[16.8,24]};
    setState(() { _bookFormat = format; if (format != 'سفارشی') { _widthController.text = sizes[format]![0].toString(); _heightController.text = sizes[format]![1].toString(); } });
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
    final pixelsPerCm = height / _bookHeightCm.clamp(1.0, 60.0);
    final spineWidth = (_thicknessCm * pixelsPerCm).clamp(3.0, height * 0.45);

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
        fit: BoxFit.contain,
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
          width: 178 * (_bookWidthCm / 14.5),
          height: 255 * (_bookHeightCm / 21.5),
        ),
      ),
    );
  }

  Widget _stackedBooks() {
    // A horizontal book is rendered as a perspective-compressed top cover
    // over a visible page block. This avoids squeezing the portrait artwork
    // into a thin strip, which was the main source of the old flat appearance.
    final double bookW = (250 * (_bookWidthCm / 14.5)).clamp(190.0, 310.0).toDouble();
    final double bookH = (300 * (_bookHeightCm / 21.5)).clamp(220.0, 390.0).toDouble();
    final double projectedH = (bookH * 0.34).clamp(78.0, 132.0).toDouble();
    final double depth = (bookW * 0.075).clamp(14.0, 24.0).toDouble();

    Widget oneBook(int index) {
      final angle = _realistic ? (index.isEven ? -0.018 : 0.014) : 0.0;
      return Positioned(
        left: 10.0 + (index.isOdd ? 5.0 : 0.0),
        bottom: index.toDouble() * (depth + 27),
        child: Transform.rotate(
          angle: angle,
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            width: bookW + 22,
            height: projectedH + depth + 10,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 5,
                  right: 0,
                  bottom: 0,
                  height: depth + 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8DFC9),
                      border: Border.all(
                        color: const Color(0xFFB8AA91),
                        width: 0.7,
                      ),
                      boxShadow: _realistic
                          ? [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.22),
                                blurRadius: 9,
                                offset: const Offset(4, 6),
                              ),
                            ]
                          : null,
                    ),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Container(
                          height: 1,
                          color: const Color(0xFFB7A98F).withOpacity(0.7),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 10,
                  bottom: depth + 3,
                  height: projectedH,
                  child: ClipPath(
                    clipper: _BookTopClipper(),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFF292929),
                        boxShadow: _realistic
                            ? [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.28),
                                  blurRadius: 8,
                                  offset: const Offset(3, 5),
                                ),
                              ]
                            : null,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: CustomPaint(
                          painter: _PerspectiveBookCoverPainter(
                            image: _coverImage!,
                            realistic: _realistic,
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_realistic)
                  Positioned(
                    left: 9,
                    right: 18,
                    bottom: depth + 4,
                    height: 3,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withOpacity(0.55),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: bookW + 42,
      height: (projectedH + depth + 10) + 2 * (depth + 27),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: List.generate(3, oneBook),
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
                bottom: 255,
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
        pixelRatio: 3.0,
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
  void dispose() {
    _coverImage?.dispose();
    _spineController.dispose();
    _widthController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Cover Mockup'),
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

                        _sectionTitle('۴. ابعاد واقعی و ضخامت عطف'),
                        DropdownButtonFormField<String>(value: _bookFormat, decoration: const InputDecoration(labelText: 'قطع کتاب', border: OutlineInputBorder()), items: const ['جیبی','پالتویی','رقعی','وزیری','سفارشی'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: _selectFormat),
                        const SizedBox(height: 12),
                        Row(children: [Expanded(child: TextField(controller: _widthController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'عرض جلد (cm)', border: OutlineInputBorder()), onChanged: (_) => setState(() {}))), const SizedBox(width: 10), Expanded(child: TextField(controller: _heightController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'ارتفاع جلد (cm)', border: OutlineInputBorder()), onChanged: (_) => setState(() {})))]),
                        const SizedBox(height: 12),
                        TextField(controller: _spineController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'ضخامت عطف (سانتی‌متر)', helperText: 'مقدار واردشده مستقیماً در محاسبه عرض عطف استفاده می‌شود.', border: OutlineInputBorder()), onChanged: (v) { final n = double.tryParse(v.replaceAll(',', '.')); if (n != null && n >= 0.1 && n <= 10) setState(() => _thicknessCm = n); }),
                        const SizedBox(height: 12),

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

                        Text('عطف اعمال‌شده: ${_thicknessCm.toStringAsFixed(2)} سانتی‌متر'),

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
), '');
      _message = null;
    });
  }

  double get _bookWidthCm => double.tryParse(_widthController.text.replaceAll(',', '.')) ?? 14.5;
  double get _bookHeightCm => double.tryParse(_heightController.text.replaceAll(',', '.')) ?? 21.5;

  void _selectFormat(String? format) {
    if (format == null) return;
    const sizes = <String, List<double>>{'جیبی':[11,15], 'پالتویی':[11.5,21], 'رقعی':[14.5,21.5], 'وزیری':[16.8,24]};
    setState(() { _bookFormat = format; if (format != 'سفارشی') { _widthController.text = sizes[format]![0].toString(); _heightController.text = sizes[format]![1].toString(); } });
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
    final pixelsPerCm = height / _bookHeightCm.clamp(1.0, 60.0);
    final spineWidth = (_thicknessCm * pixelsPerCm).clamp(3.0, height * 0.45);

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
        fit: BoxFit.contain,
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
          width: 178 * (_bookWidthCm / 14.5),
          height: 255 * (_bookHeightCm / 21.5),
        ),
      ),
    );
  }

  Widget _stackedBooks() {
    // A horizontal book is rendered as a perspective-compressed top cover
    // over a visible page block. This avoids squeezing the portrait artwork
    // into a thin strip, which was the main source of the old flat appearance.
    final double bookW = (250 * (_bookWidthCm / 14.5)).clamp(190.0, 310.0).toDouble();
    final double bookH = (300 * (_bookHeightCm / 21.5)).clamp(220.0, 390.0).toDouble();
    final double projectedH = (bookH * 0.34).clamp(78.0, 132.0).toDouble();
    final double depth = (bookW * 0.075).clamp(14.0, 24.0).toDouble();

    Widget oneBook(int index) {
      final angle = _realistic ? (index.isEven ? -0.018 : 0.014) : 0.0;
      return Positioned(
        left: 10.0 + (index.isOdd ? 5.0 : 0.0),
        bottom: index.toDouble() * (depth + 27),
        child: Transform.rotate(
          angle: angle,
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            width: bookW + 22,
            height: projectedH + depth + 10,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 5,
                  right: 0,
                  bottom: 0,
                  height: depth + 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8DFC9),
                      border: Border.all(
                        color: const Color(0xFFB8AA91),
                        width: 0.7,
                      ),
                      boxShadow: _realistic
                          ? [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.22),
                                blurRadius: 9,
                                offset: const Offset(4, 6),
                              ),
                            ]
                          : null,
                    ),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Container(
                          height: 1,
                          color: const Color(0xFFB7A98F).withOpacity(0.7),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 10,
                  bottom: depth + 3,
                  height: projectedH,
                  child: ClipPath(
                    clipper: _BookTopClipper(),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFF292929),
                        boxShadow: _realistic
                            ? [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.28),
                                  blurRadius: 8,
                                  offset: const Offset(3, 5),
                                ),
                              ]
                            : null,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: Image.memory(
                          _coverBytes!,
                          fit: BoxFit.cover,
                          alignment: Alignment.center,
                          filterQuality: FilterQuality.high,
                        ),
                      ),
                    ),
                  ),
                ),
                if (_realistic)
                  Positioned(
                    left: 9,
                    right: 18,
                    bottom: depth + 4,
                    height: 3,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withOpacity(0.55),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: bookW + 42,
      height: (projectedH + depth + 10) + 2 * (depth + 27),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: List.generate(3, oneBook),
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
                bottom: 285,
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
        pixelRatio: 3.0,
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
  void dispose() { _spineController.dispose(); _widthController.dispose(); _heightController.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Cover Mockup'),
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

                        _sectionTitle('۴. ابعاد واقعی و ضخامت عطف'),
                        DropdownButtonFormField<String>(value: _bookFormat, decoration: const InputDecoration(labelText: 'قطع کتاب', border: OutlineInputBorder()), items: const ['جیبی','پالتویی','رقعی','وزیری','سفارشی'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: _selectFormat),
                        const SizedBox(height: 12),
                        Row(children: [Expanded(child: TextField(controller: _widthController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'عرض جلد (cm)', border: OutlineInputBorder()), onChanged: (_) => setState(() {}))), const SizedBox(width: 10), Expanded(child: TextField(controller: _heightController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'ارتفاع جلد (cm)', border: OutlineInputBorder()), onChanged: (_) => setState(() {})))]),
                        const SizedBox(height: 12),
                        TextField(controller: _spineController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'ضخامت عطف (سانتی‌متر)', helperText: 'مقدار واردشده مستقیماً در محاسبه عرض عطف استفاده می‌شود.', border: OutlineInputBorder()), onChanged: (v) { final n = double.tryParse(v.replaceAll(',', '.')); if (n != null && n >= 0.1 && n <= 10) setState(() => _thicknessCm = n); }),
                        const SizedBox(height: 12),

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

                        Text('عطف اعمال‌شده: ${_thicknessCm.toStringAsFixed(2)} سانتی‌متر'),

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
