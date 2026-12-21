import 'package:excel_community/excel_community.dart' hide Border;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../services/excel_bibliography_importer.dart';
import '../services/book_id_validator.dart';
class AdminExcelImportScreen extends StatefulWidget {
  const AdminExcelImportScreen({super.key});

  @override
  State<AdminExcelImportScreen> createState() =>
      _AdminExcelImportScreenState();
}

class _AdminExcelImportScreenState extends State<AdminExcelImportScreen> {
  bool _loading = false;
  bool _importing = false;

  String? _fileName;
  String? _error;
  String? _message;

  List<_ImportRow> _rows = [];

  // Pagination
  int _pageSize = 50;
  int _currentPage = 0;

  // Keep all parsed rows for import, but show only invalid rows in the report.
  List<_ImportRow> get _reportRows =>
      _rows.where((row) => row.problems.isNotEmpty).toList(growable: false);

  int get _pageCount => _reportRows.isEmpty
      ? 1
      : (_reportRows.length / _pageSize).ceil();

  int get _pageStart => _currentPage * _pageSize;

  int get _pageEnd =>
      (_pageStart + _pageSize).clamp(0, _reportRows.length);

  List<_ImportRow> get _visibleRows =>
      _reportRows.sublist(_pageStart, _pageEnd);

  static const Map<String, List<String>> _aliases = {
    'recordId': [
      'Record ID', 'Record Id', 'شناسه رکورد',
    ],
    'bookId': [
      'Book ID', 'Book id', 'BookID',
      'شناسه کتاب', 'کد کتاب',
    ],
    'translatedTitle': [
      'Title', 'Translated Title',
      'Title in Translation Language',
      'عنوان در زبان ترجمه', 'عنوان ترجمه',
    ],
    'persianTitle': [
      'Persian Title', 'Farsi Title', 'عنوان فارسی',
    ],
    'author': [
      'Author', 'Author / Compiler',
      'Author / Collector', 'نویسنده',
      'نویسنده گردآورنده', 'نویسنده / گردآورنده',
    ],
    'translator': ['Translator', 'مترجم'],
    'editor': ['Editor', 'ویراستار'],
    'edition': ['Edition', 'ویرایش'],
    'printingNumber': ['Printing Number', 'Print Number', 'نوبت چاپ'],
    'series': ['Series', 'Froost', 'فروست'],
    'volumeNumber': ['Volume Number', 'Volume', 'شماره جلد'],
    'publicationPlace': [
      'Publication Place', 'Place of Publication', 'محل نشر',
    ],
    'publisher': ['Publisher', 'ناشر'],
    'publicationYear': [
      'Publication Year', 'Year', 'سال انتشار',
    ],
    'pageCount': [
      'Page Count', 'Pages', 'Number of Pages',
      'تعداد صفحات', 'تعداد صفحه',
    ],
    'isbn': ['ISBN', 'شابک', 'شابک (ISBN)'],
    'language': ['Language', 'Book Language', 'زبان کتاب'],
    'subjects': ['Subjects', 'موضوعات', 'موضوع'],
    'subjectCategory': [
      'SubjectCategory', 'Subject Category', 'Subject Categories',
      'Subject_Category', 'Subject_Categories', 'Subject-Category',
      'دسته موضوعی', 'دسته‌های موضوعی', 'دسته های موضوعی',
      'دسته‌بندی موضوعی', 'دسته‌بندی موضوعات', 'دسته بندی موضوعات',
    ],
    'hashtags': ['Hashtags', 'Hashtag', 'هشتگ ها', 'هشتگ‌ها', 'هشتگ','Keywords', 'Keyword', 'کلیدواژه‌ها', 'کلیدواژه ها',],
    'summary': [
      'Summary', 'Book Summary', 'Introduction',
      'خلاصه کتاب', 'خلاصه',
    ],
    'workId': [
      'workId', 'WorkId', 'Work ID', 'شناسه اثر اصلی',
    ],
    'languageCode': [
      'languageCode', 'Language Code', 'کد زبان',
    ],
    'pdfAssetPath': [
      'pdfAssetPath', 'PDF Asset Path', 'مسیر فایل PDF',
    ],
    'pdfRemoteId': [
      'pdfRemoteId', 'PDF Remote ID', 'شناسه PDF آنلاین',
    ],
    'coverImagePath': [
      'coverImagePath', 'Cover Image Path', 'مسیر تصویر جلد',
    ],
    'audiobookAssetPath': [
  'audiobookAssetPath',  'Audiobook Asset Path',  'Audiobook Attachment Path',  'Audio Path',  'مسیر پیوست صوتی',  'مسیر فایل صوتی', 'پیوست صوتی',
],
    'status': ['status', 'Status', 'وضعیت'],
    'sourcePage': ['sourcePage', 'Source Page', 'صفحه منبع'],
    'clearFields': [
      'clearFields', 'Clear Fields', 'clearfield',
      'پاک کردن فیلدها', 'پاکسازی فیلدها', 'فیلدهای قابل پاکسازی',
      'کلیرفیلد', 'پاک کردن فیلد',
    ],
  };

  Future<void> _selectFile() async {
    setState(() {
      _loading = true;
      _error = null;
      _message = null;
      _rows = [];
      _fileName = null;
      _currentPage = 0;
    });

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['xlsx'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) {
        if (mounted) {
          setState(() => _loading = false);
        }
        return;
      }

      final file = result.files.single;
      final bytes = file.bytes;

      if (bytes == null || bytes.isEmpty) {
        throw StateError('فایل انتخاب‌شده قابل خواندن نیست.');
      }

      final workbook = Excel.decodeBytes(bytes);

      if (workbook.tables.isEmpty) {
        throw StateError('فایل اکسل هیچ برگه قابل خواندنی ندارد.');
      }

      final sheet = workbook.tables['Bibliography'] ??
          workbook.tables.values.first;

      final allRows = sheet.rows;

      var headerIndex = -1;
      final headers = <String, int>{};

      for (var i = 0; i < allRows.length; i++) {
        final candidate = <String, int>{};

        for (var c = 0; c < allRows[i].length; c++) {
          final value = _normalise(_cell(allRows[i][c]));

          if (value.isNotEmpty) {
            candidate[value] = c;
          }
        }

        final detected = _detectHeaders(candidate);

        if (detected.containsKey('bookId')) {
          headerIndex = i;
          headers.addAll(detected);
          break;
        }
      }

      if (headerIndex < 0) {
        throw StateError(
          'ردیف سرستون‌ها پیدا نشد؛ ستون شناسه کتاب (Book ID) الزامی است.',
        );
      }

            final seen = <String>{};
      final parsed = <_ImportRow>[];

      for (var i = headerIndex + 1; i < allRows.length; i++) {
        final raw = allRows[i];

        if (raw.every((cell) => _cell(cell).trim().isEmpty)) {
          continue;
        }

        String field(String key) {
          final column = headers[key];

          if (column == null || column >= raw.length) {
            return '';
          }

          return _cell(raw[column]).trim();
        }

        final bookId = field('bookId').toUpperCase();
        final translatedTitle = field('translatedTitle');

        final problems = <String>[];

        if (bookId.isEmpty) {
          problems.add('شناسه کتاب وارد نشده است.');
        }

               // کد زبان می‌تواند جدید و دارای طول متفاوت باشد.
        // فقط قالب کلی شناسه بررسی می‌شود:
        // پیشوند زبان با ۲ تا ۸ حرف انگلیسی + چهار رقم.
        final idMatch =
            RegExp(r'^([A-Z]{2,8})(\d{4})$').firstMatch(bookId);

        if (bookId.isNotEmpty && idMatch == null) {
          problems.add(
            'قالب شناسه کتاب معتبر نیست؛ نمونه‌ها: UR0001 و ARM0001.',
          );
        }

        if (bookId.isNotEmpty && !seen.add(bookId)) {
          problems.add('این شناسه کتاب در همین فایل تکراری است.');
        }

        final fields = <String, String>{
          'عنوان ترجمه': translatedTitle,
          'عنوان فارسی': field('persianTitle'),
          'نویسنده / گردآورنده': field('author'),
          'مترجم': field('translator'),
          'ویراستار': field('editor'),
          'ویرایش': field('edition'),
          'نوبت چاپ': field('printingNumber'),
          'فروست': field('series'),
          'شماره جلد': field('volumeNumber'),
          'محل نشر': field('publicationPlace'),
          'ناشر': field('publisher'),
          'سال انتشار': field('publicationYear'),
          'تعداد صفحات': field('pageCount'),
          'شابک': field('isbn'),
          'زبان کتاب': field('language'),
          'موضوعات': field('subjects'),
          'دسته موضوعی': field('subjectCategory'),
          'کلیدواژه‌ها': field('hashtags'),
          'خلاصه کتاب': field('summary'),
        };

        final technicalFields = <String, String>{
          'recordId': field('recordId'),
          'workId': field('workId'),
          'languageCode': field('languageCode'),
          'pdfAssetPath': field('pdfAssetPath'),
          'pdfRemoteId': field('pdfRemoteId'),
          'coverImagePath': field('coverImagePath'),
          'audiobookAssetPath': field('audiobookAssetPath'),
          'status': field('status'),
          'sourcePage': field('sourcePage'),
          'clearFields': field('clearFields'),
        };

        parsed.add(
          _ImportRow(
            excelRow: i + 1,
            bookId: bookId,
            fields: fields,
            technicalFields: technicalFields,
            problems: problems,
          ),
        );
      }

      if (!mounted) return;

      setState(() {
        _fileName = file.name;
        _rows = parsed;
        _currentPage = 0;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString().replaceFirst('Bad state: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _importRows() async {
    final validRows = _rows
        .where((row) => row.problems.isEmpty)
        .toList(growable: false);

    if (validRows.isEmpty) {
      setState(() {
        _message = 'هیچ ردیف معتبری برای ورود وجود ندارد.';
      });
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تأیید ورود اطلاعات'),
          content: Text(
            'تعداد ${validRows.length} رکورد معتبر به پایگاه داده محلی وارد یا به‌روزرسانی می‌شود.\n\n'
            'تطبیق رکوردها فقط با شناسه کتاب (Book ID) انجام می‌شود. '
            'خانه‌های خالی اطلاعات قبلی را تغییر نمی‌دهند؛ مگر فیلدی که صریحاً در clearFields مشخص شده باشد.',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('تأیید و شروع ورود'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _importing = true;
      _error = null;
      _message = null;
    });

    try {
      final records = validRows.map((row) {
        return <String, String>{
          'bookId': row.bookId,
          'translatedTitle': row.fields['عنوان ترجمه'] ?? '',
          'persianTitle': row.fields['عنوان فارسی'] ?? '',
          'author': row.fields['نویسنده / گردآورنده'] ?? '',
          'translator': row.fields['مترجم'] ?? '',
          'editor': row.fields['ویراستار'] ?? '',
          'edition': row.fields['ویرایش'] ?? '',
          'printingNumber': row.fields['نوبت چاپ'] ?? '',
          'series': row.fields['فروست'] ?? '',
          'volumeNumber': row.fields['شماره جلد'] ?? '',
          'publicationPlace': row.fields['محل نشر'] ?? '',
          'publisher': row.fields['ناشر'] ?? '',
          'publicationYear': row.fields['سال انتشار'] ?? '',
          'pageCount': row.fields['تعداد صفحات'] ?? '',
          'isbn': row.fields['شابک'] ?? '',
          'language': row.fields['زبان کتاب'] ?? '',
          'subjects': row.fields['موضوعات'] ?? '',
          'subjectCategories': row.fields['دسته موضوعی'] ?? '',
          'hashtags': row.fields['کلیدواژه‌ها'] ?? '',
          'summary': row.fields['خلاصه کتاب'] ?? '',
          ...row.technicalFields,
        };
      }).toList(growable: false);

      final count =
          await ExcelBibliographyImporter.instance.importRows(records);

      if (!mounted) return;

      setState(() {
        _importing = false;
        _message =
            '$count رکورد با موفقیت وارد یا به‌روزرسانی شد.';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('ذخیره $count رکورد با موفقیت انجام شد.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _importing = false;
        _error = error.toString().replaceFirst('Bad state: ', '');
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('ورود اطلاعات ناموفق بود: $_error'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  static Map<String, int> _detectHeaders(
    Map<String, int> candidate,
  ) {
    final result = <String, int>{};

    for (final entry in _aliases.entries) {
      for (final alias in entry.value) {
        final normalized = _normalise(alias);

        if (candidate.containsKey(normalized)) {
          result[entry.key] = candidate[normalized]!;
          break;
        }
      }
    }

    return result;
  }

  static String _cell(dynamic cell) =>
      cell?.value?.toString() ?? '';

  static String _normalise(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll('ي', 'ی')
        .replaceAll('ك', 'ک')
        .replaceAll('\u200c', '')
        .replaceAll(RegExp(r'[\s_\-./\\()،,:;؛؟]+'), '');
  }

  int get _validCount =>
      _rows.where((row) => row.problems.isEmpty).length;

  int get _invalidCount =>
      _rows.where((row) => row.problems.isNotEmpty).length;

  void _goToPage(int page) {
    setState(() {
      _currentPage = page.clamp(0, _pageCount - 1);
    });
  }

  Widget _paginationControls() {
    final colors = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('رکورد در هر صفحه:'),
                    const SizedBox(width: 8),
                    DropdownButton<int>(
                      value: _pageSize,
                      items: const [
                        DropdownMenuItem(
                          value: 50,
                          child: Text('۵۰'),
                        ),
                        DropdownMenuItem(
                          value: 100,
                          child: Text('۱۰۰'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;

                        setState(() {
                          _pageSize = value;
                          _currentPage = 0;
                        });
                      },
                    ),
                  ],
                ),
                Text(
                  'نمایش ${_rows.isEmpty ? 0 : _pageStart + 1} تا '
                  '$_pageEnd از ${_reportRows.length} ردیف خطادار',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'صفحه اول',
                  onPressed: _currentPage == 0
                      ? null
                      : () => _goToPage(0),
                  icon: const Icon(Icons.first_page),
                ),
                IconButton(
                  tooltip: 'صفحه قبل',
                  onPressed: _currentPage == 0
                      ? null
                      : () => _goToPage(_currentPage - 1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'صفحه ${_currentPage + 1} از $_pageCount',
                    style: TextStyle(
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'صفحه بعد',
                  onPressed: _currentPage >= _pageCount - 1
                      ? null
                      : () => _goToPage(_currentPage + 1),
                  icon: const Icon(Icons.chevron_right),
                ),
                IconButton(
                  tooltip: 'صفحه آخر',
                  onPressed: _currentPage >= _pageCount - 1
                      ? null
                      : () => _goToPage(_pageCount - 1),
                  icon: const Icon(Icons.last_page),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
Widget _statCard({
    required String label,
    required int count,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.22)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    count.toString(),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: color,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  Text(
                    label,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _notice(String text, {required bool isError}) {
    final colors = Theme.of(context).colorScheme;
    final color = isError ? colors.error : colors.primary;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError
                ? Icons.error_outline
                : Icons.check_circle_outline,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SelectableText(
              text,
              style: TextStyle(color: color, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('ورود اطلاعات از اکسل'),
        centerTitle: false,
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1050),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        colors.primaryContainer,
                        colors.surfaceContainerHighest,
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: colors.surface.withOpacity(0.75),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          Icons.drive_folder_upload_outlined,
                          size: 32,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ورود گروهی کتاب‌شناسی',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'فایل اکسل را انتخاب کنید، ردیف‌ها را بررسی کنید و سپس اطلاعات معتبر را ثبت کنید.',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: colors.outlineVariant),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.description_outlined,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'انتخاب فایل منبع',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'فایل استاندارد با پسوند XLSX را انتخاب کنید. برگه Bibliography در اولویت خواندن قرار دارد.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: (_loading || _importing)
                              ? null
                              : _selectFile,
                          icon: _loading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.folder_open),
                          label: Text(
                            _loading
                                ? 'در حال خواندن فایل...'
                                : 'انتخاب فایل Excel',
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              vertical: 15,
                            ),
                          ),
                        ),
                        if (_fileName != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.table_view_outlined),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _fileName!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const Icon(
                                  Icons.check_circle,
                                  color: Colors.green,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (_loading || _importing) ...[
                  const SizedBox(height: 14),
                  const LinearProgressIndicator(),
                  const SizedBox(height: 6),
                  Text(
                    _loading
                        ? 'در حال بررسی ساختار فایل...'
                        : 'در حال ثبت اطلاعات در پایگاه داده...',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  _notice(_error!, isError: true),
                ],
                if (_message != null) ...[
                  const SizedBox(height: 14),
                  _notice(_message!, isError: false),
                ],
                if (_fileName != null) ...[
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'گزارش بررسی فایل',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        '${_invalidCount} ردیف خطادار',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _statCard(
                        label: 'کل ردیف‌ها',
                        count: _rows.length,
                        icon: Icons.list_alt,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 10),
                      _statCard(
                        label: 'معتبر',
                        count: _validCount,
                        icon: Icons.check_circle_outline,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 10),
                      _statCard(
                        label: 'دارای خطا',
                        count: _invalidCount,
                        icon: Icons.warning_amber_rounded,
                        color: colors.error,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (_validCount > 0)
                    FilledButton.icon(
                      onPressed: _importing ? null : _importRows,
                      icon: _importing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.save_alt),
                      label: Text(
                        _importing
                            ? 'در حال ثبت...'
                            : 'ثبت $_validCount ردیف معتبر در پایگاه داده',
                      ),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  if (_invalidCount > 0) ...[
                    const SizedBox(height: 10),
                    Text(
                      'ردیف‌های دارای خطا ثبت نمی‌شوند. جزئیات هر ردیف را باز کنید.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (_rows.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(18),
                        child: Text(
                          'پس از ردیف سرستون‌ها، رکوردی برای ورود پیدا نشد.',
                        ),
                      ),
                    )
                  else if (_invalidCount == 0)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(18),
                        child: Row(
                          children: [
                            Icon(Icons.check_circle, color: Colors.green),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'هیچ خطایی پیدا نشد. همه ردیف‌ها معتبر هستند؛ جزئیات ردیف‌های سالم در گزارش نمایش داده نمی‌شود.',
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    _paginationControls(),
                    const SizedBox(height: 8),
                    ..._visibleRows.map(
                      (row) => _ImportRowCard(row: row),
                    ),
                    const SizedBox(height: 8),
                    _paginationControls(),
                  ],
                ],
                const SizedBox(height: 16),
                Card(
                  elevation: 0,
                  color: colors.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.shield_outlined),
                            SizedBox(width: 9),
                            Text(
                              'قواعد ایمنی ورود اطلاعات',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 10),
                        Text(
                          '• تطبیق رکوردها فقط بر اساس Book ID انجام می‌شود.\n'
                          '• شناسه رکوردهای موجود تغییر نمی‌کند.\n'
                          '• خانه‌های خالی اطلاعات قبلی را پاک نمی‌کنند.\n'
                          '• ردیف‌های دارای خطا وارد نمی‌شوند.\n'
                          '• عملیات ثبت در یک تراکنش انجام می‌شود؛ در صورت خطای ثبت، تغییرات تراکنش بازگردانده می‌شود.',
                          style: TextStyle(height: 1.8),
                        ),
                      ],
                    ),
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

class _ImportRow {
  const _ImportRow({
    required this.excelRow,
    required this.bookId,
    required this.fields,
    required this.technicalFields,
    required this.problems,
  });

  final int excelRow;
  final String bookId;
  final Map<String, String> fields;
  final Map<String, String> technicalFields;
  final List<String> problems;
}

class _ImportRowCard extends StatelessWidget {
  const _ImportRowCard({required this.row});

  final _ImportRow row;

  @override
  Widget build(BuildContext context) {
    final valid = row.problems.isEmpty;
    final colors = Theme.of(context).colorScheme;
    final statusColor = valid ? Colors.green : colors.error;
    final title = row.fields['عنوان ترجمه'] ?? '';

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 9),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: statusColor.withOpacity(0.28),
        ),
      ),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: statusColor.withOpacity(0.12),
          child: Text(
            row.excelRow.toString(),
            style: TextStyle(
              color: statusColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          title.isEmpty ? 'بدون عنوان' : title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          'شناسه کتاب: ${row.bookId.isEmpty ? "—" : row.bookId}',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              valid ? Icons.check_circle : Icons.error_outline,
              color: statusColor,
            ),
            const SizedBox(width: 6),
            Text(
              valid ? 'معتبر' : 'نیازمند اصلاح',
              style: TextStyle(
                color: statusColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...row.fields.entries.map((entry) {
                  if (entry.value.isEmpty) {
                    return const SizedBox.shrink();
                  }

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 145,
                          child: Text(
                            entry.key,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Expanded(
                          child: SelectableText(entry.value),
                        ),
                      ],
                    ),
                  );
                }),
                if (row.problems.isNotEmpty) ...[
                  const Divider(height: 22),
                  ...row.problems.map(
                    (problem) => Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 18,
                            color: colors.error,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              problem,
                              style: TextStyle(
                                color: colors.error,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (row.technicalFields.values.any(
                  (value) => value.isNotEmpty,
                )) ...[
                  const Divider(height: 22),
                  const Text(
                    'اطلاعات فنی و پیوست‌ها',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 7),
                  ...row.technicalFields.entries
                      .where((entry) => entry.value.isNotEmpty)
                      .map(
                        (entry) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: SelectableText(
                            '${entry.key}: ${entry.value}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
