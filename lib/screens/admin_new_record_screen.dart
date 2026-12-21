import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import '../models/book.dart';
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
  bool _loadingRecord = false;
  String? _editingBookId;
  Book? _loadedBook;

  List<TextEditingController> get _controllers => [
        _bookId, _title, _persianTitle, _language, _languageCode, _author,
        _translator, _editor, _edition, _printingNumber, _series,
        _volumeNumber, _publisher, _publicationPlace, _publicationYear,
        _pageCount, _isbn, _subjects, _subjectCategories, _hashtags, _summary,
      ];

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _message(String value, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value),
        backgroundColor: error ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    String? hint,
    int maxLines = 1,
    String? Function(String?)? validator,
    bool readOnly = false,
  }) {
    final colors = Theme.of(context).colorScheme;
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
        filled: true,
        fillColor: colors.surfaceContainerHighest.withOpacity(0.28),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
      ),
    );
  }

  Widget _fieldGrid(List<Widget> fields) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 3
            : constraints.maxWidth >= 560
                ? 2
                : 1;
        final gap = 10.0;
        final width =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: 10,
          children: fields
              .map((field) => SizedBox(width: width, child: field))
              .toList(growable: false),
        );
      },
    );
  }

  Widget _section(String title, IconData icon, Widget child) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 19, color: colors.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }

  void _fillFromBook(Book book) {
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

  Future<void> _lookupRecord() async {
    if (_saving || _loadingRecord) return;
    final id = _bookId.text.trim().toUpperCase();
    if (!RegExp(r'^[A-Z]{2,8}\d{4}$').hasMatch(id)) {
      _message('شناسه معتبر وارد کنید؛ مانند UR0001.', error: true);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _loadingRecord = true);
    try {
      final book = await CatalogDatabase.instance.getBook(id);
      if (!mounted) return;
      if (book == null) {
        setState(() {
          _loadingRecord = false;
          _editingBookId = null;
          _loadedBook = null;
          _bookId.text = id;
        });
        _message('رکوردی با این Book ID پیدا نشد؛ می‌توانید آن را ثبت کنید.');
        return;
      }

      setState(() {
        _fillFromBook(book);
        _loadedBook = book;
        _editingBookId = id;
        _loadingRecord = false;
      });
      _message('اطلاعات رکورد $id فراخوانی شد؛ پس از اصلاح، ذخیره را بزنید.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadingRecord = false);
      _message('فراخوانی رکورد ناموفق بود: $error', error: true);
    }
  }

  void _startNewRecord() {
    for (final controller in _controllers) {
      controller.clear();
    }
    setState(() {
      _editingBookId = null;
      _loadedBook = null;
    });
  }

  List<String> _fieldsToClear(Book? old) {
    if (old == null) return const [];
    final result = <String>[];
    void check(String key, TextEditingController controller, String? oldValue) {
      if ((oldValue ?? '').trim().isNotEmpty &&
          controller.text.trim().isEmpty) {
        result.add(key);
      }
    }

    check('persianTitle', _persianTitle, old.persianTitle);
    check('author', _author, old.author);
    check('translator', _translator, old.translator);
    check('editor', _editor, old.editor);
    check('edition', _edition, old.edition);
    check('printingNumber', _printingNumber, old.printingNumber);
    check('series', _series, old.series);
    check('volumeNumber', _volumeNumber, old.volumeNumber);
    check('publisher', _publisher, old.publisher);
    check('publicationPlace', _publicationPlace, old.publicationPlace);
    check('publicationYear', _publicationYear, old.publicationYear?.toString());
    check('pageCount', _pageCount, old.pageCount?.toString());
    check('isbn', _isbn, old.isbn);
    check('subjects', _subjects, old.subjects);
    check('subjectCategories', _subjectCategories, old.subjectCategories);
    check('hashtags', _hashtags, old.hashtags);
    check('summary', _summary, old.summaryText);
    return result;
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
      if (_editingBookId == null && existing != null) {
        throw StateError(
          'این Book ID قبلاً ثبت شده است؛ ابتدا «فراخوانی رکورد» را بزنید.',
        );
      }
      if (_editingBookId != null && existing == null) {
        throw StateError('رکورد برای ویرایش دیگر در پایگاه داده وجود ندارد.');
      }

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
          'isbn': _isbn.text.trim(),
          'subjects': _subjects.text.trim(),
          'subjectCategories': _subjectCategories.text.trim(),
          'hashtags': _hashtags.text.trim(),
          'summary': _summary.text.trim(),
          'clearFields': _fieldsToClear(_loadedBook).join(','),
        },
      ]);

      if (!mounted) return;
      _message(_editingBookId == null
          ? 'رکورد جدید با موفقیت ثبت شد.'
          : 'تغییرات رکورد $bookId با موفقیت ذخیره شد.');
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      _message(error.toString().replaceFirst('Bad state: ', ''),
          error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final editing = _editingBookId != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'ویرایش رکورد' : 'ثبت / ویرایش رکورد'),
        actions: [
          if (editing)
            TextButton.icon(
              onPressed: (_saving || _loadingRecord) ? null : _startNewRecord,
              icon: const Icon(Icons.add),
              label: const Text('رکورد جدید'),
            ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: FilledButton.icon(
              onPressed: (_saving || _loadingRecord) ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(editing ? 'ذخیره ویرایش' : 'ثبت رکورد'),
            ),
          ),
        ],
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                children: [
                  if (editing)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.edit_note,
                              color: theme.colorScheme.onPrimaryContainer),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'در حال ویرایش رکورد ${_editingBookId ?? ''}',
                              style: TextStyle(
                                color: theme.colorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  _section(
                    'شناسه و مشخصات اصلی',
                    Icons.menu_book_outlined,
                    Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _field(
                                'شناسه کتاب (Book ID) *',
                                _bookId,
                                hint: 'مثلاً UR0001',
                                readOnly: editing,
                                validator: (value) {
                                  final v = (value ?? '').trim().toUpperCase();
                                  return RegExp(r'^[A-Z]{2,8}\d{4}$')
                                          .hasMatch(v)
                                      ? null
                                      : 'قالب شناسه مانند UR0001 باشد.';
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.tonalIcon(
                              onPressed:
                                  (_saving || _loadingRecord) ? null : _lookupRecord,
                              icon: _loadingRecord
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : const Icon(Icons.manage_search),
                              label: const Text('فراخوانی'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _fieldGrid([
                          _field(
                            'عنوان در زبان ترجمه *',
                            _title,
                            validator: (value) =>
                                (value ?? '').trim().isEmpty
                                    ? 'عنوان ترجمه الزامی است.'
                                    : null,
                          ),
                          _field('عنوان فارسی', _persianTitle),
                          _field('زبان کتاب', _language),
                          _field('کد زبان', _languageCode),
                        ]),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  _section(
                    'پدیدآورندگان',
                    Icons.people_outline,
                    _fieldGrid([
                      _field('نویسنده / گردآورنده', _author),
                      _field('مترجم', _translator),
                      _field('ویراستار', _editor),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  _section(
                    'اطلاعات نشر',
                    Icons.local_library_outlined,
                    _fieldGrid([
                      _field('ویرایش', _edition),
                      _field('نوبت چاپ', _printingNumber),
                      _field('فروست', _series),
                      _field('شماره جلد', _volumeNumber),
                      _field('ناشر', _publisher),
                      _field('محل نشر', _publicationPlace),
                      _field('سال انتشار', _publicationYear),
                      _field('تعداد صفحات', _pageCount),
                      _field('شابک', _isbn),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  _section(
                    'موضوع‌شناسی',
                    Icons.category_outlined,
                    _fieldGrid([
                      _field('موضوعات (با / جدا شود)', _subjects),
                      _field('دسته‌بندی موضوعی (با / جدا شود)',
                          _subjectCategories),
                      _field('کلیدواژه‌ها', _hashtags),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  _section(
                    'خلاصه کتاب',
                    Icons.notes_outlined,
                    _field('خلاصه کتاب', _summary, maxLines: 4),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: (_saving || _loadingRecord) ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(editing ? Icons.save_outlined : Icons.add),
                    label: Text(_saving
                        ? 'در حال ذخیره...'
                        : editing
                            ? 'ذخیره تغییرات رکورد'
                            : 'ثبت رکورد جدید'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'برای ویرایش، Book ID را وارد و «فراخوانی» را انتخاب کنید. '
                    'اطلاعات خالیِ بدون درخواست پاک‌سازی، مقدار قبلی را حفظ می‌کند.',
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.center,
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
