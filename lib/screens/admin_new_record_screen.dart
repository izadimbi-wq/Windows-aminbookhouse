import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import '../services/excel_bibliography_importer.dart';

class AdminNewRecordScreen extends StatefulWidget {
  const AdminNewRecordScreen({super.key});

  @override
  State<AdminNewRecordScreen> createState() => _AdminNewRecordScreenState();
}

class _AdminNewRecordScreenState extends State<AdminNewRecordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _bookId = TextEditingController();
  final _title = TextEditingController();
  final _persianTitle = TextEditingController();
  final _language = TextEditingController();
  final _languageCode = TextEditingController();
  final _author = TextEditingController();
  final _translator = TextEditingController();
  final _editor = TextEditingController();
  final _edition = TextEditingController();
  final _printingNumber = TextEditingController();
  final _series = TextEditingController();
  final _volumeNumber = TextEditingController();
  final _publisher = TextEditingController();
  final _publicationPlace = TextEditingController();
  final _publicationYear = TextEditingController();
  final _pageCount = TextEditingController();
  final _isbn = TextEditingController();
  final _subjects = TextEditingController();
  final _subjectCategories = TextEditingController();
  final _hashtags = TextEditingController();
  final _summary = TextEditingController();

  bool _saving = false;

  @override
  void dispose() {
    for (final controller in [
      _bookId, _title, _persianTitle, _language, _languageCode, _author,
      _translator, _editor, _edition, _printingNumber, _series, _volumeNumber, _publisher,
      _publicationPlace, _publicationYear, _pageCount, _isbn, _subjects,
      _subjectCategories, _hashtags, _summary,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    String? hint,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      textDirection: TextDirection.rtl,
      textInputAction: maxLines > 1 ? TextInputAction.newline : TextInputAction.next,
      minLines: maxLines > 1 ? 3 : 1,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final bookId = _bookId.text.trim().toUpperCase();
    final match = RegExp(r'^([A-Z]{2,8})(\d{4})$').firstMatch(bookId);
    if (match == null) return;

    setState(() => _saving = true);
    try {
      final existing = await CatalogDatabase.instance.getBook(bookId);
      if (existing != null) {
        throw StateError('این Book ID قبلاً ثبت شده است: $bookId');
      }

      final normalizedIsbn = _isbn.text.trim()
          .replaceAll('۰', '0').replaceAll('۱', '1')
          .replaceAll('۲', '2').replaceAll('۳', '3')
          .replaceAll('۴', '4').replaceAll('۵', '5')
          .replaceAll('۶', '6').replaceAll('۷', '7')
          .replaceAll('۸', '8').replaceAll('۹', '9')
          .replaceAll('٠', '0').replaceAll('١', '1')
          .replaceAll('٢', '2').replaceAll('٣', '3')
          .replaceAll('٤', '4').replaceAll('٥', '5')
          .replaceAll('٦', '6').replaceAll('٧', '7')
          .replaceAll('٨', '8').replaceAll('٩', '9');

      final languageCode = _languageCode.text.trim().isNotEmpty
          ? _languageCode.text.trim().toLowerCase()
          : match.group(1)!.toLowerCase();

      // Reuse the validated Excel import pipeline so manual entry and Excel
      // entry follow identical Book ID, normalization, and database rules.
      await ExcelBibliographyImporter.instance.importRows([
        {
          'bookId': bookId,
          'translatedTitle': _title.text.trim(),
          'persianTitle': _persianTitle.text.trim(),
          'language': _language.text.trim().isEmpty
              ? languageCode
              : _language.text.trim(),
          'languageCode': languageCode,
          'author': _author.text.trim(),
          'translator': _translator.text.trim(),
          'editor': _editor.text.trim(),
          'edition': _edition.text.trim(),
          'printingNumber': _printingNumber.text.trim(),
          'series': _series.text.trim(),
          'volumeNumber': _volumeNumber.text.trim(),
          'publisher': _publisher.text.trim(),
          'publicationPlace': _publicationPlace.text.trim(),
          'publicationYear': _publicationYear.text.trim(),
          'pageCount': _pageCount.text.trim(),
          'isbn': normalizedIsbn,
          'subjects': _subjects.text.trim(),
          'subjectCategories': _subjectCategories.text.trim(),
          'hashtags': _hashtags.text.trim(),
          'summary': _summary.text.trim(),
          'clearFields': '',
        },
      ]);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('رکورد جدید با موفقیت ثبت شد.')),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Bad state: ', '')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('ثبت رکورد جدید'),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 16, height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: const Text('ثبت رکورد'),
            ),
          ),
        ],
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                children: [
                  Text(
                    'مشخصات نسخه کتاب',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  LayoutBuilder(builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 700 ? 2 : 1;
                    return GridView.count(
                      crossAxisCount: columns,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 6,
                      // Keep each grid tile close to the actual field height.
                      // The previous ratios left a large blank area below fields.
                      childAspectRatio: columns == 2 ? 8.2 : 6.2,
                      children: [
                        _field('شناسه کتاب (Book ID) *', _bookId,
                          hint: 'مثلاً UR0001',
                          validator: (value) {
                            final v = (value ?? '').trim().toUpperCase();
                            return RegExp(r'^[A-Z]{2,8}\d{4}$').hasMatch(v)
                                ? null : 'قالب شناسه مانند UR0001 باشد.';
                          }),
                        _field('عنوان فارسی', _persianTitle),
                        _field('زبان کتاب', _language),
                        _field('کد زبان (اختیاری)', _languageCode),
                        _field('دسته‌بندی موضوعی', _subjectCategories),
                      ],
                    );
                  }),
                  const SizedBox(height: 8),
                  LayoutBuilder(builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 560 ? 2 : 1;
                    return GridView.count(
                      crossAxisCount: columns,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 6,
                      childAspectRatio: columns == 2 ? 8.2 : 6.2,
                      children: [
                        _field('عنوان در زبان ترجمه *', _title,
                          validator: (value) => (value ?? '').trim().isEmpty
                              ? 'عنوان ترجمه الزامی است.' : null),
                        _field('نویسنده / گردآورنده', _author),
                        _field('مترجم', _translator),
                        _field('ویراستار', _editor),
                      ],
                    );
                  }),
                  const SizedBox(height: 8),
                  LayoutBuilder(builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 560 ? 2 : 1;
                    return GridView.count(
                      crossAxisCount: columns,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 6,
                      childAspectRatio: columns == 2 ? 8.2 : 6.2,
                      children: [
                        _field('موضوعات (با / جدا شود)', _subjects),
                        _field('کلیدواژه‌ها', _hashtags),
                      ],
                    );
                  }),
                  const SizedBox(height: 8),
                  LayoutBuilder(builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 900
                        ? 4
                        : constraints.maxWidth >= 560
                            ? 2
                            : 1;
                    return GridView.count(
                      crossAxisCount: columns,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 6,
                      childAspectRatio: columns == 4 ? 5.8 : columns == 2 ? 8.2 : 6.2,
                      children: [
                        _field('ناشر', _publisher),
                        _field('محل نشر', _publicationPlace),
                        _field('سال نشر', _publicationYear),
                        _field('ویرایش', _edition),
                        _field('شماره جلد', _volumeNumber),
                        _field('تعداد صفحات', _pageCount),
                        _field('شابک', _isbn,
                          hint: '۱۰ تا ۱۲ رقم',
                          validator: (value) {
                            final v = (value ?? '').trim();
                            if (v.isEmpty) return null;
                            return RegExp(r'^[0-9۰-۹٠-٩]{10,12}
                        _field('فروست', _series),
                        _field('نوبت چاپ', _printingNumber),
                      ],
                    );
                  }),
                  const SizedBox(height: 8),
                  _field('خلاصه کتاب', _summary, maxLines: 5),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 18, height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add_circle_outline),
                    label: Text(_saving ? 'در حال ثبت...' : 'ثبت رکورد جدید'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '* فیلدهای الزامی؛ سایر مشخصات اختیاری‌اند. Book ID کلید یکتای رکورد است.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
).hasMatch(v)
                                ? null
                                : 'شابک باید فقط شامل ۱۰ تا ۱۲ رقم باشد.';
                          }),
                        _field('فروست', _series),
                        _field('نوبت چاپ', _printingNumber),
                      ],
                    );
                  }),
                  const SizedBox(height: 8),
                  _field('خلاصه کتاب', _summary, maxLines: 5),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 18, height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add_circle_outline),
                    label: Text(_saving ? 'در حال ثبت...' : 'ثبت رکورد جدید'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '* فیلدهای الزامی؛ سایر مشخصات اختیاری‌اند. Book ID کلید یکتای رکورد است.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
