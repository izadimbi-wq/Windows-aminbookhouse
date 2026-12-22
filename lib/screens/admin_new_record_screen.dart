import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import '../models/book.dart';
import '../services/excel_bibliography_importer.dart';

class AdminNewRecordScreen extends StatefulWidget {
  const AdminNewRecordScreen({super.key, this.book});

  final Book? book;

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
  final _clearFields = TextEditingController();

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final book = widget.book;
    if (book == null) return;
    _bookId.text = book.catalogId ?? '';
    _title.text = book.title;
    _persianTitle.text = book.persianTitle ?? '';
    _language.text = book.language ?? '';
    _languageCode.text = book.languageCode ?? '';
    _author.text = book.author ?? '';
    _translator.text = book.translator ?? '';
    _editor.text = book.editor ?? '';
    _edition.text = book.edition ?? '';
    _printingNumber.text = book.printingNumber ?? '';
    _series.text = book.series ?? '';
    _volumeNumber.text = book.volumeNumber ?? '';
    _publisher.text = book.publisher ?? '';
    _publicationPlace.text = book.publicationPlace ?? '';
    _publicationYear.text = book.publicationYear?.toString() ?? '';
    _pageCount.text = book.pageCount?.toString() ?? '';
    _isbn.text = book.isbn ?? '';
    _subjects.text = book.subjects ?? '';
    _subjectCategories.text = book.subjectCategories ?? '';
    _hashtags.text = book.hashtags ?? '';
    _summary.text = book.summaryText ?? '';
  }

  @override
  void dispose() {
    for (final controller in [
      _bookId,
      _title,
      _persianTitle,
      _language,
      _languageCode,
      _author,
      _translator,
      _editor,
      _edition,
      _printingNumber,
      _series,
      _volumeNumber,
      _publisher,
      _publicationPlace,
      _publicationYear,
      _pageCount,
      _isbn,
      _subjects,
      _subjectCategories,
      _hashtags,
      _summary,
      _clearFields,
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
    bool readOnly = false,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      textDirection: TextDirection.rtl,
      textInputAction:
          maxLines > 1 ? TextInputAction.newline : TextInputAction.next,
      minLines: maxLines > 1 ? 3 : 1,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.primary,
            width: 1.5,
          ),
        ),
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }

  Widget _grid(
    BoxConstraints constraints, {
    required List<Widget> children,
    int? wideColumns,
  }) {
    final columns = wideColumns ??
        (constraints.maxWidth >= 560 ? 2 : 1);
    final ratio = columns >= 4
        ? 5.8
        : columns == 2
            ? 8.2
            : 6.2;
    return GridView.count(
      crossAxisCount: columns,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 7,
      childAspectRatio: ratio,
      children: children,
    );
  }

  Widget _section({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 13),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: colors.outlineVariant, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 18, color: colors.onPrimaryContainer),
              ),
              const SizedBox(width: 9),
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.onSurface,
                    ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Divider(
                  color: colors.outlineVariant,
                  thickness: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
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
      final clearRequest = _clearFields.text.toLowerCase();
      const protectedAttachmentFields = [
        'pdfassetpath', 'pdfremoteid', 'coverimagepath',
        'audiobookassetpath', 'audiobookattachmentpath', 'audiopath',
        'مسیرفایلpdf', 'شناسهpdfآنلاین', 'مسیرتصویرجلد',
        'مسیرپیوستصوتی', 'مسیرفایلصوتی',
      ];
      if (protectedAttachmentFields.any(clearRequest.contains)) {
        throw StateError('برای حفظ پیوند فایل‌ها، پاک‌کردن فیلدهای پیوست از این فرم مجاز نیست.');
      }
      final existing = await CatalogDatabase.instance.getBook(bookId);
      if (widget.book == null && existing != null) {
        throw StateError('این Book ID قبلاً ثبت شده است: $bookId');
      }
      if (widget.book != null &&
          (existing == null || existing.id != widget.book!.id)) {
        throw StateError('رکورد برای ویرایش پیدا نشد یا شناسه آن تغییر کرده است.');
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
          'clearFields': _clearFields.text.trim(),
        },
      ]);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.book == null
              ? 'رکورد جدید با موفقیت ثبت شد.'
              : 'ویرایش رکورد با موفقیت ذخیره شد.'),
        ),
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
        title: Text(widget.book == null ? 'ثبت رکورد جدید' : 'ویرایش رکورد'),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(widget.book == null ? 'ثبت رکورد' : 'ذخیره ویرایش'),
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                children: [
                  _section(
                    title: 'شناسه و مشخصات پایه',
                    icon: Icons.menu_book_outlined,
                    child: LayoutBuilder(
                      builder: (context, constraints) => _grid(
                        constraints,
                        children: [
                          _field(
                            'شناسه کتاب (Book ID) *',
                            _bookId,
                            hint: 'مثلاً UR0001',
                            readOnly: widget.book != null,
                            validator: (value) {
                              final v = (value ?? '').trim().toUpperCase();
                              return RegExp(r'^[A-Z]{2,8}\d{4}$').hasMatch(v)
                                  ? null
                                  : 'قالب شناسه مانند UR0001 باشد.';
                            },
                          ),
                          _field('عنوان فارسی', _persianTitle),
                          _field('زبان کتاب', _language),
                          _field('کد زبان (اختیاری)', _languageCode),
                          _field('دسته‌بندی موضوعی', _subjectCategories),
                        ],
                      ),
                    ),
                  ),
                  _section(
                    title: 'عنوان و پدیدآورندگان',
                    icon: Icons.people_alt_outlined,
                    child: LayoutBuilder(
                      builder: (context, constraints) => _grid(
                        constraints,
                        children: [
                          _field(
                            'عنوان در زبان ترجمه *',
                            _title,
                            validator: (value) =>
                                (value ?? '').trim().isEmpty
                                    ? 'عنوان ترجمه الزامی است.'
                                    : null,
                          ),
                          _field('نویسنده / گردآورنده', _author),
                          _field('مترجم', _translator),
                          _field('ویراستار', _editor),
                        ],
                      ),
                    ),
                  ),
                  _section(
                    title: 'موضوعات و کلیدواژه‌ها',
                    icon: Icons.tag_outlined,
                    child: LayoutBuilder(
                      builder: (context, constraints) => _grid(
                        constraints,
                        children: [
                          _field('موضوعات (با / جدا شود)', _subjects),
                          _field('کلیدواژه‌ها', _hashtags),
                        ],
                      ),
                    ),
                  ),
                  _section(
                    title: 'اطلاعات نشر و نسخه',
                    icon: Icons.library_books_outlined,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth >= 900
                            ? 4
                            : constraints.maxWidth >= 560
                                ? 2
                                : 1;
                        final publicationFields = constraints.maxWidth >= 560
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: _field('محل نشر', _publicationPlace),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    flex: 5,
                                    child: _field('ناشر', _publisher),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    flex: 2,
                                    child: _field('سال نشر', _publicationYear),
                                  ),
                                ],
                              )
                            : Column(
                                children: [
                                  _field('محل نشر', _publicationPlace),
                                  const SizedBox(height: 8),
                                  _field('ناشر', _publisher),
                                  const SizedBox(height: 8),
                                  _field('سال نشر', _publicationYear),
                                ],
                              );
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            publicationFields,
                            const SizedBox(height: 8),
                            _grid(
                              constraints,
                              wideColumns: columns,
                              children: [
                                _field('ویرایش', _edition),
                                _field('شماره جلد', _volumeNumber),
                                _field('تعداد صفحات', _pageCount),
                                _field(
                                  'شابک',
                                  _isbn,
                                  hint: '۱۰ تا ۱۲ رقم',
                                  validator: (value) {
                                    final v = (value ?? '').trim();
                                    if (v.isEmpty) return null;
                                    return RegExp(r'^[0-9۰-۹٠-٩]{10,12}
                      },
                    ),
                  ),
                  _section(
                    title: 'خلاصه کتاب',
                    icon: Icons.notes_outlined,
                    child: _field('خلاصه کتاب', _summary, maxLines: 5),
                  ),
                  if (widget.book != null)
                    _section(
                      title: 'پاک‌کردن فیلدهای انتخابی',
                      icon: Icons.cleaning_services_outlined,
                      child: _field(
                        'نام فیلدها برای پاک‌کردن (با ویرگول جدا کنید)',
                        _clearFields,
                        hint: 'مثلاً isbn, summary, subjects',
                        maxLines: 2,
                      ),
                    ),
                  const SizedBox(height: 2),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add_circle_outline),
                    label: Text(
                      _saving
                          ? 'در حال ذخیره...'
                          : widget.book == null
                              ? 'ثبت رکورد جدید'
                              : 'ذخیره تغییرات',
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    '* فیلدهای الزامی؛ سایر مشخصات اختیاری‌اند. '
                    'Book ID کلید یکتای رکورد است. در ویرایش، فیلد خالی حفظ می‌شود؛ '
                    'برای پاک‌کردن مقدار، نام آن را در بخش پاک‌کردن فیلدهای انتخابی وارد کنید.',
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
)
                                            .hasMatch(v)
                                        ? null
                                        : 'شابک باید فقط شامل ۱۰ تا ۱۲ رقم باشد.';
                                  },
                                ),
                                _field('فروست', _series),
                                _field('نوبت چاپ', _printingNumber),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  _section(
                    title: 'خلاصه کتاب',
                    icon: Icons.notes_outlined,
                    child: _field('خلاصه کتاب', _summary, maxLines: 5),
                  ),
                  if (widget.book != null)
                    _section(
                      title: 'پاک‌کردن فیلدهای انتخابی',
                      icon: Icons.cleaning_services_outlined,
                      child: _field(
                        'نام فیلدها برای پاک‌کردن (با ویرگول جدا کنید)',
                        _clearFields,
                        hint: 'مثلاً isbn, summary, subjects',
                        maxLines: 2,
                      ),
                    ),
                  const SizedBox(height: 2),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add_circle_outline),
                    label: Text(
                      _saving
                          ? 'در حال ذخیره...'
                          : widget.book == null
                              ? 'ثبت رکورد جدید'
                              : 'ذخیره تغییرات',
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    '* فیلدهای الزامی؛ سایر مشخصات اختیاری‌اند. '
                    'Book ID کلید یکتای رکورد است. در ویرایش، فیلد خالی حفظ می‌شود؛ '
                    'برای پاک‌کردن مقدار، نام آن را در بخش پاک‌کردن فیلدهای انتخابی وارد کنید.',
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
