
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:file_saver/file_saver.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// کارگاه مستقل طراحی جلد کتاب
///
/// این صفحه فقط ابزار طراحی و خروجی گرفتن از جلد است.
/// هیچ تغییری در بانک اطلاعات، Excel یا همگام‌سازی Android ایجاد نمی‌کند.
class AdminCoverDesignerScreen extends StatefulWidget {
  const AdminCoverDesignerScreen({super.key});

  @override
  State<AdminCoverDesignerScreen> createState() =>
      _AdminCoverDesignerScreenState();
}

class _AdminCoverDesignerScreenState
    extends State<AdminCoverDesignerScreen> {
  final GlobalKey _previewKey = GlobalKey();

  final TextEditingController _titleController =
      TextEditingController();

  final TextEditingController _authorController =
      TextEditingController();

  final TextEditingController _translatorController =
      TextEditingController();

  final TextEditingController _publisherController =
      TextEditingController();

  final TextEditingController _backTextController =
      TextEditingController();

  final List<Color> _palettes = const [
    Color(0xFF17324D),
    Color(0xFF263D36),
    Color(0xFF702F35),
    Color(0xFF49366E),
    Color(0xFFB18A45),
    Color(0xFF333333),
    Color(0xFFE8DCC5),
    Color(0xFFF0EDE5),
  ];

  Color _backgroundColor = const Color(0xFF17324D);
  Color _textColor = Colors.white;

  bool _showBackCover = true;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();

    _titleController.text = 'عنوان کتاب';
    _authorController.text = 'نام نویسنده';
    _translatorController.text = 'نام مترجم';
    _publisherController.text = 'ناشر';
    _backTextController.text =
        'در این قسمت می‌توانید توضیح کوتاهی درباره کتاب، '
        'معرفی نویسنده و محتوای اثر بنویسید.';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _translatorController.dispose();
    _publisherController.dispose();
    _backTextController.dispose();
    super.dispose();
  }

  Future<Uint8List?> _capturePreview() async {
    try {
      await WidgetsBinding.instance.endOfFrame;

      final context = _previewKey.currentContext;
      if (context == null) return null;

      final renderObject = context.findRenderObject();
      if (renderObject is! RenderRepaintBoundary) return null;

      final ui.Image image = await renderObject.toImage(
        pixelRatio: 3,
      );

      final byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );

      image.dispose();

      if (byteData == null) return null;
      return byteData.buffer.asUint8List();
    } catch (e) {
      _showMessage('ساخت تصویر جلد ناموفق بود: $e');
      return null;
    }
  }

  Future<void> _exportPng() async {
    if (_isExporting) return;

    setState(() => _isExporting = true);

    try {
      final bytes = await _capturePreview();

      if (bytes == null) {
        _showMessage('امکان تهیه تصویر جلد وجود ندارد.');
        return;
      }

      await FileSaver.instance.saveFile(
        name: 'aminbookhouse_cover',
        bytes: bytes,
        ext: 'png',
        mimeType: MimeType.png,
      );

      _showMessage('خروجی PNG آماده شد.');
    } catch (e) {
      _showMessage('خطا در ذخیره PNG: $e');
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Future<void> _exportPdf() async {
    if (_isExporting) return;

    setState(() => _isExporting = true);

    try {
      final imageBytes = await _capturePreview();

      if (imageBytes == null) {
        _showMessage('امکان تهیه تصویر جلد وجود ندارد.');
        return;
      }

      final document = pw.Document();

      final coverImage = pw.MemoryImage(imageBytes);

      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (context) {
            return pw.Center(
              child: pw.Image(
                coverImage,
                fit: pw.BoxFit.contain,
              ),
            );
          },
        ),
      );

      final pdfBytes = await document.save();

      await FileSaver.instance.saveFile(
        name: 'aminbookhouse_cover',
        bytes: pdfBytes,
        ext: 'pdf',
        mimeType: MimeType.pdf,
      );

      _showMessage('خروجی PDF آماده شد.');
    } catch (e) {
      _showMessage('خطا در ساخت PDF: $e');
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        textDirection: TextDirection.rtl,
        onChanged: (_) {
          setState(() {});
        },
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          alignLabelWithHint: maxLines > 1,
        ),
      ),
    );
  }

  Widget _buildColorPalette() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: _palettes.map((color) {
        final selected = color == _backgroundColor;

        return InkWell(
          onTap: () {
            setState(() {
              _backgroundColor = color;
            });
          },
          borderRadius: BorderRadius.circular(30),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected
                    ? Theme.of(context).colorScheme.primary
                    : Colors.grey.shade400,
                width: selected ? 3 : 1,
              ),
            ),
            child: selected
                ? const Icon(
                    Icons.check,
                    color: Colors.white,
                    size: 20,
                  )
                : null,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCoverPanel({
    required bool isFront,
  }) {
    final title = _titleController.text.trim();
    final author = _authorController.text.trim();
    final translator = _translatorController.text.trim();
    final publisher = _publisherController.text.trim();

    return Expanded(
      flex: 10,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _backgroundColor,
          border: Border.all(
            color: Colors.white.withOpacity(0.22),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (isFront) ...[
              const SizedBox(height: 8),
              Text(
                publisher,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _textColor.withOpacity(0.8),
                  fontSize: 9,
                ),
              ),
              const Spacer(),
              Text(
                title.isEmpty ? 'عنوان کتاب' : title,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  color: _textColor,
                  fontSize: 20,
                  height: 1.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: 42,
                height: 2,
                color: _textColor.withOpacity(0.8),
              ),
              const SizedBox(height: 14),
              Text(
                author,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  color: _textColor,
                  fontSize: 11,
                ),
              ),
              if (translator.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'ترجمه: $translator',
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    color: _textColor.withOpacity(0.85),
                    fontSize: 9,
                  ),
                ),
              ],
              const Spacer(),
              Icon(
                Icons.menu_book_rounded,
                color: _textColor.withOpacity(0.7),
                size: 30,
              ),
              const SizedBox(height: 8),
            ] else ...[
              const SizedBox(height: 4),
              Text(
                title.isEmpty ? 'عنوان کتاب' : title,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              const Divider(color: Colors.white30),
              Expanded(
                child: Align(
                  alignment: Alignment.topRight,
                  child: Text(
                    _backTextController.text,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.justify,
                    style: TextStyle(
                      color: _textColor.withOpacity(0.9),
                      fontSize: 9,
                      height: 1.7,
                    ),
                  ),
                ),
              ),
              Text(
                publisher,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  color: _textColor.withOpacity(0.8),
                  fontSize: 9,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSpine() {
    return Container(
      width: 25,
      decoration: BoxDecoration(
        color: _backgroundColor.withOpacity(0.88),
        border: Border.symmetric(
          vertical: BorderSide(
            color: Colors.white.withOpacity(0.2),
          ),
        ),
      ),
      child: RotatedBox(
        quarterTurns: 1,
        child: Center(
          child: Text(
            _titleController.text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _textColor,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPreview() {
    return RepaintBoundary(
      key: _previewKey,
      child: Container(
        width: double.infinity,
        color: const Color(0xFFE5E1D9),
        padding: const EdgeInsets.all(12),
        child: AspectRatio(
          aspectRatio: 1.55,
          child: Row(
            textDirection: TextDirection.ltr,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_showBackCover)
                _buildCoverPanel(isFront: false),
              if (_showBackCover) _buildSpine(),
              _buildCoverPanel(isFront: true),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 20,
        bottom: 12,
      ),
      child: Align(
        alignment: Alignment.centerRight,
        child: Text(
          title,
          textDirection: TextDirection.rtl,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('کارگاه طراحی جلد کتاب'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSectionTitle('پیش‌نمایش جلد'),
              _buildPreview(),

              _buildSectionTitle('اطلاعات کتاب'),
              _buildTextField(
                label: 'عنوان کتاب',
                controller: _titleController,
              ),
              _buildTextField(
                label: 'نام نویسنده',
                controller: _authorController,
              ),
              _buildTextField(
                label: 'نام مترجم',
                controller: _translatorController,
              ),
              _buildTextField(
                label: 'نام ناشر',
                controller: _publisherController,
              ),
              _buildTextField(
                label: 'متن پشت جلد',
                controller: _backTextController,
                maxLines: 5,
              ),

              _buildSectionTitle('رنگ زمینه جلد'),
              _buildColorPalette(),

              _buildSectionTitle('رنگ نوشته‌ها'),
              Wrap(
                spacing: 10,
                children: [
                  ChoiceChip(
                    label: const Text('سفید'),
                    selected: _textColor == Colors.white,
                    onSelected: (_) {
                      setState(() {
                        _textColor = Colors.white;
                      });
                    },
                  ),
                  ChoiceChip(
                    label: const Text('مشکی'),
                    selected: _textColor == Colors.black,
                    onSelected: (_) {
                      setState(() {
                        _textColor = Colors.black;
                      });
                    },
                  ),
                ],
              ),

              const SizedBox(height: 12),

              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('نمایش پشت جلد و عطف'),
                value: _showBackCover,
                onChanged: (value) {
                  setState(() {
                    _showBackCover = value;
                  });
                },
              ),

              _buildSectionTitle('خروجی گرفتن'),

              FilledButton.icon(
                onPressed: _isExporting ? null : _exportPng,
                icon: const Icon(Icons.image_outlined),
                label: const Text('ذخیره جلد به صورت PNG'),
              ),

              const SizedBox(height: 10),

              OutlinedButton.icon(
                onPressed: _isExporting ? null : _exportPdf,
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('ذخیره جلد به صورت PDF'),
              ),

              if (_isExporting) ...[
                const SizedBox(height: 16),
                const Center(
                  child: CircularProgressIndicator(),
                ),
                const SizedBox(height: 8),
                const Center(
                  child: Text('در حال آماده‌سازی خروجی...'),
                ),
              ],

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
