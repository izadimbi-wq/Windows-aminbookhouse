import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';

import '../services/epub_conversion_service.dart';

/// Offline DOCX-to-EPUB workshop for the Windows administration application.
/// All conversion work is performed locally; no network or catalog access is used.
class AdminEpubWorkshopScreen extends StatefulWidget {
  const AdminEpubWorkshopScreen({super.key});

  @override
  State<AdminEpubWorkshopScreen> createState() =>
      _AdminEpubWorkshopScreenState();
}

class _AdminEpubWorkshopScreenState extends State<AdminEpubWorkshopScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _authorController = TextEditingController();

  PlatformFile? _selectedFile;
  String _language = 'fa';
  bool _rightToLeft = true;
  bool _isWorking = false;
  String _status = 'برای شروع، یک فایل Word (DOCX) یا PDF یا PDF انتخاب کنید.';
  bool _hasError = false;

  static const Map<String, String> _languages = {
    'fa': 'فارسی',
    'ar': 'عربی',
    'ur': 'اردو',
    'en': 'انگلیسی',
    'tr': 'ترکی',
    'ru': 'روسی',
    'fr': 'فرانسوی',
    'de': 'آلمانی',
    'es': 'اسپانیایی',
    'kk': 'قزاقی',
    'ps': 'پشتو',
    'ku': 'کردی',
  };

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    super.dispose();
  }

  Future<void> _pickInputFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        dialogTitle: 'انتخاب فایل Word یا PDF',
        type: FileType.custom,
        allowedExtensions: const ['docx', 'pdf'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.single;
      if (file.bytes == null && (file.path == null || file.path!.isEmpty)) {
        throw const FormatException('محتوای فایل انتخاب‌شده قابل دسترسی نیست.');
      }

      if (!mounted) return;
      setState(() {
        _selectedFile = file;
        if (_titleController.text.trim().isEmpty) {
          final name = file.name;
          _titleController.text = name.toLowerCase().endsWith('.docx')
              ? name.substring(0, name.length - 5)
              : name.toLowerCase().endsWith('.pdf')
                  ? name.substring(0, name.length - 4)
                  : name;
        }
        _status = 'فایل انتخاب شد و برای تبدیل آماده است.';
        _hasError = false;
      });
    } catch (error) {
      _showError('انتخاب فایل ناموفق بود: $error');
    }
  }

  Future<Uint8List> _readSelectedBytes() async {
    final selected = _selectedFile;
    if (selected == null) {
      throw const FormatException('ابتدا فایل Word یا PDF را انتخاب کنید.');
    }
    if (selected.bytes != null) return selected.bytes!;

    final path = selected.path;
    if (path == null || path.isEmpty) {
      throw const FormatException('مسیر فایل انتخاب‌شده معتبر نیست.');
    }
    return Uint8List.fromList(await File(path).readAsBytes());
  }

  Future<void> _convertAndSave() async {
    if (_isWorking) return;

    final title = _titleController.text.trim();
    if (_selectedFile == null) {
      _showError('ابتدا فایل Word یا PDF را انتخاب کنید.');
      return;
    }
    if (title.isEmpty) {
      _showError('عنوان کتاب را وارد کنید.');
      return;
    }

    setState(() {
      _isWorking = true;
      _status = 'در حال خواندن و تبدیل فایل در همین رایانه…';
      _hasError = false;
    });

    try {
      final inputBytes = await _readSelectedBytes();
      final extension = (_selectedFile!.extension ?? '').toLowerCase();
      final author = _authorController.text.trim().isEmpty
          ? null
          : _authorController.text.trim();
      final Uint8List epubBytes;
      if (extension == 'pdf') {
        epubBytes = await EpubConversionService.convertPdfToEpub(
          pdfBytes: inputBytes,
          bookTitle: title,
          author: author,
          language: _language,
          rightToLeft: _rightToLeft,
        );
      } else if (extension == 'docx') {
        epubBytes = EpubConversionService.convertDocxToEpub(
          docxBytes: inputBytes,
          bookTitle: title,
          author: author,
          language: _language,
          rightToLeft: _rightToLeft,
        );
      } else {
        throw const FormatException('فقط فایل‌های DOCX و PDF پشتیبانی می‌شوند.');
      }

      final suggestedName = _safeFileName(title);
      await FileSaver.instance.saveFile(
        name: suggestedName,
        bytes: epubBytes,
        fileExtension: 'epub',
      );

      if (!mounted) return;
      setState(() {
        _status = 'تبدیل با موفقیت انجام شد. فایل EPUB در محل انتخاب‌شده ذخیره شد.';
        _hasError = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('فایل EPUB با موفقیت ساخته و ذخیره شد.')),
      );
    } catch (error) {
      _showError('تبدیل یا ذخیره فایل انجام نشد: $error');
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  String _safeFileName(String value) {
    final cleaned = value
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return cleaned.isEmpty ? 'Aminbookhouse-Book' : cleaned;
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() {
      _status = message;
      _hasError = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('کارگاه تبدیل Word و PDF به EPUB'),
          centerTitle: true,
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.menu_book_outlined,
                              size: 32,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'ساخت کتاب الکترونیکی EPUB',
                                style: theme.textTheme.titleLarge,
                              ),
                            ),
                            Chip(
                              avatar: const Icon(
                                Icons.offline_bolt,
                                size: 18,
                              ),
                              label: const Text('کاملاً آفلاین'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'فایل Word یا PDF روی همین رایانه پردازش می‌شود و خروجی هر دو، EPUB است. برای تبدیل اتصال به سرور لازم نیست.',
                        ),
                        const SizedBox(height: 22),
                        OutlinedButton.icon(
                          onPressed: _isWorking ? null : _pickInputFile,
                          icon: const Icon(Icons.upload_file),
                          label: Text(
                            _selectedFile == null
                                ? 'انتخاب فایل Word (DOCX) یا PDF'
                                : 'انتخاب فایل دیگر',
                          ),
                        ),
                        if (_selectedFile != null) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.description_outlined),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _selectedFile!.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(
                                  '${(_selectedFile!.size / 1024).toStringAsFixed(1)} KB',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        TextField(
                          controller: _titleController,
                          enabled: !_isWorking,
                          decoration: const InputDecoration(
                            labelText: 'عنوان کتاب',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _authorController,
                          enabled: !_isWorking,
                          decoration: const InputDecoration(
                            labelText: 'نویسنده (اختیاری)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          value: _language,
                          decoration: const InputDecoration(
                            labelText: 'زبان کتاب',
                            border: OutlineInputBorder(),
                          ),
                          items: _languages.entries
                              .map(
                                (entry) => DropdownMenuItem<String>(
                                  value: entry.key,
                                  child: Text(
                                    '${entry.value} (${entry.key})',
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: _isWorking
                              ? null
                              : (value) {
                                  if (value == null) return;
                                  setState(() {
                                    _language = value;
                                    _rightToLeft = const {
                                      'fa',
                                      'ar',
                                      'ur',
                                      'ps',
                                      'ku',
                                    }.contains(value);
                                  });
                                },
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('چینش راست‌به‌چپ (RTL)'),
                          subtitle: const Text(
                            'برای فارسی، عربی، اردو و زبان‌های راست‌چین',
                          ),
                          value: _rightToLeft,
                          onChanged: _isWorking
                              ? null
                              : (value) =>
                                  setState(() => _rightToLeft = value),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _isWorking ? null : _convertAndSave,
                          icon: _isWorking
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.auto_awesome),
                          label: Text(
                            _isWorking
                                ? 'در حال تبدیل…'
                                : 'تبدیل و ذخیره EPUB',
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: _hasError
                                ? theme.colorScheme.errorContainer
                                : theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                _hasError
                                    ? Icons.error_outline
                                    : Icons.info_outline,
                                color: _hasError
                                    ? theme.colorScheme.onErrorContainer
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 10),
                              Expanded(child: Text(_status)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'محدودیت نسخه فعلی: در Word، متن و تیترها منتقل می‌شوند؛ در PDF، متن‌های قابل انتخاب استخراج می‌شوند. PDFهای اسکن‌شده به OCR نیاز دارند. تصاویر، جدول‌ها و صفحه‌آرایی پیچیده هنوز به‌طور کامل منتقل نمی‌شوند.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
