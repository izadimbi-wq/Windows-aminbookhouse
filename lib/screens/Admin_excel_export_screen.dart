
import 'package:excel_community/excel_community.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../services/android_release_service.dart';
import '../services/excel_bibliography_importer.dart';

class AdminExcelImportScreen extends StatefulWidget {
  const AdminExcelImportScreen({super.key});

  @override
  State<AdminExcelImportScreen> createState() =>
      _AdminExcelImportScreenState();
}

class _AdminExcelImportScreenState
    extends State<AdminExcelImportScreen> {
  bool _loading = false;
  bool _importing = false;
  bool _publishing = false;

  String? _fileName;
  String? _error;
  String? _message;
  String? _publishStatus;

  List<_ImportRow> _rows = [];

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
    'hashtags': [
      'Hashtags', 'Hashtag', 'هشتگ ها', 'هشتگ‌ها', 'هشتگ',
    ],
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
    'status': ['status', 'وضعیت'],
    'sourcePage': ['sourcePage', 'Source Page', 'صفحه منبع'],
    'clearFields': ['clearFields', 'Clear Fields'],
  };

  Future<void> _selectFile() async {
    setState(() {
      _loading = true;
      _error = null;
      _message = null;
      _publishStatus = null;
      _rows = [];
      _fileName = null;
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
        throw StateError(
          'The selected file could not be read.',
        );
      }

      final workbook = Excel.decodeBytes(bytes);

      if (workbook.tables.isEmpty) {
        throw StateError(
          'The workbook contains no readable worksheet.',
        );
      }

      final sheet = workbook.tables['Bibliography'] ??
          workbook.tables.values.first;

      final allRows = sheet.rows;

      var headerIndex = -1;
      final headers = <String, int>{};

      for (var i = 0; i < allRows.length; i++) {
        final candidate = <String, int>{};

        for (var c = 0; c < allRows[i].length; c++) {
          final value = _normalise(
            _cell(allRows[i][c]),
          );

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
          'Could not find a header row containing Book ID.',
        );
      }

      if (!headers.containsKey('translatedTitle')) {
        throw StateError(
          'The Excel file must contain the translated title column.',
        );
      }

      final seen = <String>{};
      final parsed = <_ImportRow>[];

      for (var i = headerIndex + 1; i < allRows.length; i++) {
        final raw = allRows[i];

        if (raw.every(
          (cell) => _cell(cell).trim().isEmpty,
        )) {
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
        final languageCode = field('languageCode').toLowerCase();

        final problems = <String>[];

        if (bookId.isEmpty) {
          problems.add('Missing Book ID');
        }

        if (translatedTitle.isEmpty) {
          problems.add('Missing translated title');
        }

        final idMatch =
            RegExp(r'^([A-Z]{2})(\d{4})$').firstMatch(bookId);

        if (bookId.isNotEmpty && idMatch == null) {
          problems.add(
            'Invalid Book ID format. Expected UR0001 style.',
          );
        }

        if (idMatch != null) {
          const prefixes = {
            'AR': 'ar',
            'EN': 'en',
            'FA': 'fa',
            'UR': 'ur',
            'TR': 'tr',
            'KK': 'kk',
            'HA': 'ha',
            'SW': 'sw',
            'PS': 'ps',
            'KU': 'ku',
            'KS': 'ku-sor',
            'SQ': 'sq',
            'DE': 'de',
            'ES': 'es',
            'IT': 'it',
            'SV': 'sv',
            'MS': 'ms',
            'BN': 'bn',
            'BS': 'bs',
            'AZ': 'az',
            'TH': 'th',
            'ZH': 'zh',
            'RU': 'ru',
            'FR': 'fr',
            'HI': 'hi',
            'PT': 'pt',
            'EL': 'el',
          };

          final expectedCode = prefixes[idMatch.group(1)];

          if (expectedCode == null) {
            problems.add('Unsupported Book ID language prefix');
          } else if (languageCode.isNotEmpty &&
              languageCode != expectedCode) {
            problems.add(
              'Book ID prefix does not match languageCode',
            );
          }
        }

        if (bookId.isNotEmpty && !seen.add(bookId)) {
          problems.add('Duplicate Book ID in this file');
        }

        final fields = <String, String>{
          'Translated title': translatedTitle,
          'Persian title': field('persianTitle'),
          'Author / Compiler': field('author'),
          'Translator': field('translator'),
          'Editor': field('editor'),
          'Publication place': field('publicationPlace'),
          'Publisher': field('publisher'),
          'Publication year': field('publicationYear'),
          'Page count': field('pageCount'),
          'ISBN': field('isbn'),
          'Book language': field('language'),
          'Subjects': field('subjects'),
          'Hashtags': field('hashtags'),
          'Summary': field('summary'),
        };

        final technicalFields = <String, String>{
          'recordId': field('recordId'),
          'workId': field('workId'),
          'languageCode': field('languageCode'),
          'pdfAssetPath': field('pdfAssetPath'),
          'pdfRemoteId': field('pdfRemoteId'),
          'coverImagePath': field('coverImagePath'),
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
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error
            .toString()
            .replaceFirst('Bad state: ', '');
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
        _message = 'There are no valid rows to import.';
      });
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm Excel import'),
        content: Text(
          'Import ${validRows.length} valid row(s) into the local '
          'catalog database?\n\n'
          'Existing records will be updated by Book ID. '
          'Blank cells will preserve existing values.\n\n'
          'After the local import, the Android catalog will be '
          'synchronized automatically if a GitHub token is saved.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Import'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _importing = true;
      _publishing = false;
      _error = null;
      _message = null;
      _publishStatus = null;
    });

    var localImportCompleted = false;
    var importedCount = 0;

    try {
      final records = validRows.map((row) {
        return <String, String>{
          'bookId': row.bookId,
          'translatedTitle':
              row.fields['Translated title'] ?? '',
          'persianTitle':
              row.fields['Persian title'] ?? '',
          'author':
              row.fields['Author / Compiler'] ?? '',
          'translator':
              row.fields['Translator'] ?? '',
          'editor':
              row.fields['Editor'] ?? '',
          'publicationPlace':
              row.fields['Publication place'] ?? '',
          'publisher':
              row.fields['Publisher'] ?? '',
          'publicationYear':
              row.fields['Publication year'] ?? '',
          'pageCount':
              row.fields['Page count'] ?? '',
          'isbn':
              row.fields['ISBN'] ?? '',
          'language':
              row.fields['Book language'] ?? '',
          'subjects':
              row.fields['Subjects'] ?? '',
          'hashtags':
              row.fields['Hashtags'] ?? '',
          'summary':
              row.fields['Summary'] ?? '',
          ...row.technicalFields,
        };
      }).toList(growable: false);

      importedCount = await ExcelBibliographyImporter
          .instance
          .importRows(records);

      localImportCompleted = true;

      if (!mounted) return;

      setState(() {
        _publishing = true;
        _publishStatus = 'Local import completed. Checking GitHub credentials...';
        _message =
            'Successfully imported or updated $importedCount record(s) locally.';
      });

      final token =
          await AndroidReleaseService.instance.readSavedToken();

      if (token == null || token.trim().isEmpty) {
        if (!mounted) return;

        setState(() {
          _importing = false;
          _publishing = false;
          _publishStatus =
              'Android synchronization was not started because no GitHub token is saved.';
          _message =
              'Local import successful: $importedCount record(s). '
              'Open Android Update & Release and save your GitHub token '
              'to enable automatic synchronization.';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Local import completed. GitHub token is required '
              'for Android synchronization.',
            ),
          ),
        );
        return;
      }

      final result =
          await AndroidReleaseService.instance.synchronizeAndBuild(
        token: token,
        onProgress: (message) {
          if (!mounted) return;
          setState(() {
            _publishStatus = message;
          });
        },
      );

      if (!mounted) return;

      setState(() {
        _importing = false;
        _publishing = false;
        _publishStatus =
            'Android release completed successfully: ${result.version}';
        _message =
            'Local import and Android publication completed. '
            '$importedCount local record(s) imported; '
            '${result.added} added, ${result.updated} updated, '
            '${result.deleted} deleted in the Android catalog.';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Android APK is ready: ${result.version}',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      final cleanError = error
          .toString()
          .replaceFirst('Bad state: ', '')
          .replaceFirst('Exception: ', '');

      setState(() {
        _importing = false;
        _publishing = false;

        if (localImportCompleted) {
          _message =
              'Local import succeeded: $importedCount record(s). '
              'However, Android synchronization or APK building failed.';
          _publishStatus = 'Android publication failed.';
          _error = cleanError;
        } else {
          _error = cleanError;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            localImportCompleted
                ? 'Local import succeeded, but Android publication failed.'
                : 'Import failed: $cleanError',
          ),
          backgroundColor:
              Theme.of(context).colorScheme.error,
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
        .replaceAll(
          RegExp(r'[\s_\-./\\()،,:;؛؟]+'),
          '',
        );
  }

  int get _validCount =>
      _rows.where((row) => row.problems.isEmpty).length;

  int get _invalidCount =>
      _rows.where((row) => row.problems.isNotEmpty).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Excel Import'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Select the bibliography Excel file, review its rows, '
            'and then save valid records into the local database. '
            'If GitHub credentials are saved, Android synchronization '
            'and APK building will start automatically after import.',
          ),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed:
                  (_loading || _importing) ? null : _selectFile,
              icon: const Icon(Icons.file_open),
              label: const Text('Select Excel File (.xlsx)'),
            ),
          ),
          if (_loading || _importing) ...[
            const SizedBox(height: 20),
            const LinearProgressIndicator(),
          ],
          if (_publishing) ...[
            const SizedBox(height: 14),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Publishing the Windows catalog and building Android APK. '
                        'Please keep this window open.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (_publishStatus != null) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  _publishStatus!,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(
              _error!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
          if (_message != null) ...[
            const SizedBox(height: 16),
            Text(
              _message!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (_fileName != null) ...[
            const SizedBox(height: 18),
            Text(
              'File: $_fileName',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _CountChip(label: 'Rows', count: _rows.length),
                _CountChip(label: 'Valid', count: _validCount),
                _CountChip(label: 'Invalid', count: _invalidCount),
              ],
            ),
            const SizedBox(height: 16),
            if (_validCount > 0) ...[
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed:
                      _importing ? null : _importRows,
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
                        ? 'Importing and publishing...'
                        : 'Import valid rows to database',
                  ),
                ),
              ),
            ],
            if (_rows.isEmpty)
              const Text(
                'No bibliography rows were found below the header.',
              )
            else
              ..._rows.map(
                (row) => _ImportRowCard(row: row),
              ),
          ],
          const SizedBox(height: 24),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Safety: Book ID values are preserved. '
                'Existing internal record IDs are not changed. '
                'All rows are saved in one database transaction. '
                'If an error occurs during the database import, '
                'the transaction is rolled back. '
                'A GitHub or Android build failure does not undo '
                'a successful local database import.',
              ),
            ),
          ),
        ],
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

class _CountChip extends StatelessWidget {
  const _CountChip({
    required this.label,
    required this.count,
  });

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text('$label: $count'),
    );
  }
}

class _ImportRowCard extends StatelessWidget {
  const _ImportRowCard({required this.row});

  final _ImportRow row;

  @override
  Widget build(BuildContext context) {
    final valid = row.problems.isEmpty;

    final color = valid
        ? Colors.green
        : Theme.of(context).colorScheme.error;

    final title = row.fields['Translated title'] ?? '';

    return Card(
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.12),
          child: Text(row.excelRow.toString()),
        ),
        title: Text(
          title.isEmpty ? '(Untitled row)' : title,
        ),
        subtitle: Text('Book ID: ${row.bookId}'),
        trailing: Text(
          valid ? 'VALID' : 'INVALID',
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
          ),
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
                    padding: const EdgeInsets.symmetric(vertical: 4),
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
                ...row.problems.map(
                  (problem) => Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      problem,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:excel_community/excel_community.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../services/android_release_service.dart';
import '../services/excel_bibliography_importer.dart';

class AdminExcelImportScreen extends StatefulWidget {
  const AdminExcelImportScreen({super.key});

  @override
  State<AdminExcelImportScreen> createState() =>
      _AdminExcelImportScreenState();
}

class _AdminExcelImportScreenState
    extends State<AdminExcelImportScreen> {
  bool _loading = false;
  bool _importing = false;
  bool _publishing = false;

  String? _fileName;
  String? _error;
  String? _message;
  String? _publishStatus;

  List<_ImportRow> _rows = [];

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
    'hashtags': [
      'Hashtags', 'Hashtag', 'هشتگ ها', 'هشتگ‌ها', 'هشتگ',
    ],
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
    'status': ['status', 'وضعیت'],
    'sourcePage': ['sourcePage', 'Source Page', 'صفحه منبع'],
    'clearFields': ['clearFields', 'Clear Fields'],
  };

  Future<void> _selectFile() async {
    setState(() {
      _loading = true;
      _error = null;
      _message = null;
      _publishStatus = null;
      _rows = [];
      _fileName = null;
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
        throw StateError(
          'The selected file could not be read.',
        );
      }

      final workbook = Excel.decodeBytes(bytes);

      if (workbook.tables.isEmpty) {
        throw StateError(
          'The workbook contains no readable worksheet.',
        );
      }

      final sheet = workbook.tables['Bibliography'] ??
          workbook.tables.values.first;

      final allRows = sheet.rows;

      var headerIndex = -1;
      final headers = <String, int>{};

      for (var i = 0; i < allRows.length; i++) {
        final candidate = <String, int>{};

        for (var c = 0; c < allRows[i].length; c++) {
          final value = _normalise(
            _cell(allRows[i][c]),
          );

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
          'Could not find a header row containing Book ID.',
        );
      }

      if (!headers.containsKey('translatedTitle')) {
        throw StateError(
          'The Excel file must contain the translated title column.',
        );
      }

      final seen = <String>{};
      final parsed = <_ImportRow>[];

      for (var i = headerIndex + 1; i < allRows.length; i++) {
        final raw = allRows[i];

        if (raw.every(
          (cell) => _cell(cell).trim().isEmpty,
        )) {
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
        final languageCode = field('languageCode').toLowerCase();

        final problems = <String>[];

        if (bookId.isEmpty) {
          problems.add('Missing Book ID');
        }

        if (translatedTitle.isEmpty) {
          problems.add('Missing translated title');
        }

        final idMatch =
            RegExp(r'^([A-Z]{2})(\d{4})$').firstMatch(bookId);

        if (bookId.isNotEmpty && idMatch == null) {
          problems.add(
            'Invalid Book ID format. Expected UR0001 style.',
          );
        }

        if (idMatch != null) {
          const prefixes = {
            'AR': 'ar',
            'EN': 'en',
            'FA': 'fa',
            'UR': 'ur',
            'TR': 'tr',
            'KK': 'kk',
            'HA': 'ha',
            'SW': 'sw',
            'PS': 'ps',
            'KU': 'ku',
            'KS': 'ku-sor',
            'SQ': 'sq',
            'DE': 'de',
            'ES': 'es',
            'IT': 'it',
            'SV': 'sv',
            'MS': 'ms',
            'BN': 'bn',
            'BS': 'bs',
            'AZ': 'az',
            'TH': 'th',
            'ZH': 'zh',
            'RU': 'ru',
            'FR': 'fr',
            'HI': 'hi',
            'PT': 'pt',
            'EL': 'el',
          };

          final expectedCode = prefixes[idMatch.group(1)];

          if (expectedCode == null) {
            problems.add('Unsupported Book ID language prefix');
          } else if (languageCode.isNotEmpty &&
              languageCode != expectedCode) {
            problems.add(
              'Book ID prefix does not match languageCode',
            );
          }
        }

        if (bookId.isNotEmpty && !seen.add(bookId)) {
          problems.add('Duplicate Book ID in this file');
        }

        final fields = <String, String>{
          'Translated title': translatedTitle,
          'Persian title': field('persianTitle'),
          'Author / Compiler': field('author'),
          'Translator': field('translator'),
          'Editor': field('editor'),
          'Publication place': field('publicationPlace'),
          'Publisher': field('publisher'),
          'Publication year': field('publicationYear'),
          'Page count': field('pageCount'),
          'ISBN': field('isbn'),
          'Book language': field('language'),
          'Subjects': field('subjects'),
          'Hashtags': field('hashtags'),
          'Summary': field('summary'),
        };

        final technicalFields = <String, String>{
          'recordId': field('recordId'),
          'workId': field('workId'),
          'languageCode': field('languageCode'),
          'pdfAssetPath': field('pdfAssetPath'),
          'pdfRemoteId': field('pdfRemoteId'),
          'coverImagePath': field('coverImagePath'),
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
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error
            .toString()
            .replaceFirst('Bad state: ', '');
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
        _message = 'There are no valid rows to import.';
      });
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm Excel import'),
        content: Text(
          'Import ${validRows.length} valid row(s) into the local '
          'catalog database?\n\n'
          'Existing records will be updated by Book ID. '
          'Blank cells will preserve existing values.\n\n'
          'After the local import, the Android catalog will be '
          'synchronized automatically if a GitHub token is saved.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Import'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _importing = true;
      _publishing = false;
      _error = null;
      _message = null;
      _publishStatus = null;
    });

    var localImportCompleted = false;
    var importedCount = 0;

    try {
      final records = validRows.map((row) {
        return <String, String>{
          'bookId': row.bookId,
          'translatedTitle':
              row.fields['Translated title'] ?? '',
          'persianTitle':
              row.fields['Persian title'] ?? '',
          'author':
              row.fields['Author / Compiler'] ?? '',
          'translator':
              row.fields['Translator'] ?? '',
          'editor':
              row.fields['Editor'] ?? '',
          'publicationPlace':
              row.fields['Publication place'] ?? '',
          'publisher':
              row.fields['Publisher'] ?? '',
          'publicationYear':
              row.fields['Publication year'] ?? '',
          'pageCount':
              row.fields['Page count'] ?? '',
          'isbn':
              row.fields['ISBN'] ?? '',
          'language':
              row.fields['Book language'] ?? '',
          'subjects':
              row.fields['Subjects'] ?? '',
          'hashtags':
              row.fields['Hashtags'] ?? '',
          'summary':
              row.fields['Summary'] ?? '',
          ...row.technicalFields,
        };
      }).toList(growable: false);

      importedCount = await ExcelBibliographyImporter
          .instance
          .importRows(records);

      localImportCompleted = true;

      if (!mounted) return;

      setState(() {
        _publishing = true;
        _publishStatus = 'Local import completed. Checking GitHub credentials...';
        _message =
            'Successfully imported or updated $importedCount record(s) locally.';
      });

      final token =
          await AndroidReleaseService.instance.readSavedToken();

      if (token == null || token.trim().isEmpty) {
        if (!mounted) return;

        setState(() {
          _importing = false;
          _publishing = false;
          _publishStatus =
              'Android synchronization was not started because no GitHub token is saved.';
          _message =
              'Local import successful: $importedCount record(s). '
              'Open Android Update & Release and save your GitHub token '
              'to enable automatic synchronization.';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Local import completed. GitHub token is required '
              'for Android synchronization.',
            ),
          ),
        );
        return;
      }

      final result =
          await AndroidReleaseService.instance.synchronizeAndBuild(
        token: token,
        onProgress: (message) {
          if (!mounted) return;
          setState(() {
            _publishStatus = message;
          });
        },
      );

      if (!mounted) return;

      setState(() {
        _importing = false;
        _publishing = false;
        _publishStatus =
            'Android release completed successfully: ${result.version}';
        _message =
            'Local import and Android publication completed. '
            '$importedCount local record(s) imported; '
            '${result.added} added, ${result.updated} updated, '
            '${result.deleted} deleted in the Android catalog.';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Android APK is ready: ${result.version}',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      final cleanError = error
          .toString()
          .replaceFirst('Bad state: ', '')
          .replaceFirst('Exception: ', '');

      setState(() {
        _importing = false;
        _publishing = false;

        if (localImportCompleted) {
          _message =
              'Local import succeeded: $importedCount record(s). '
              'However, Android synchronization or APK building failed.';
          _publishStatus = 'Android publication failed.';
          _error = cleanError;
        } else {
          _error = cleanError;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            localImportCompleted
                ? 'Local import succeeded, but Android publication failed.'
                : 'Import failed: $cleanError',
          ),
          backgroundColor:
              Theme.of(context).colorScheme.error,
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
        .replaceAll(
          RegExp(r'[\s_\-./\\()،,:;؛؟]+'),
          '',
        );
  }

  int get _validCount =>
      _rows.where((row) => row.problems.isEmpty).length;

  int get _invalidCount =>
      _rows.where((row) => row.problems.isNotEmpty).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Excel Import'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Select the bibliography Excel file, review its rows, '
            'and then save valid records into the local database. '
            'If GitHub credentials are saved, Android synchronization '
            'and APK building will start automatically after import.',
          ),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed:
                  (_loading || _importing) ? null : _selectFile,
              icon: const Icon(Icons.file_open),
              label: const Text('Select Excel File (.xlsx)'),
            ),
          ),
          if (_loading || _importing) ...[
            const SizedBox(height: 20),
            const LinearProgressIndicator(),
          ],
          if (_publishing) ...[
            const SizedBox(height: 14),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Publishing the Windows catalog and building Android APK. '
                        'Please keep this window open.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (_publishStatus != null) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  _publishStatus!,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(
              _error!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
          if (_message != null) ...[
            const SizedBox(height: 16),
            Text(
              _message!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (_fileName != null) ...[
            const SizedBox(height: 18),
            Text(
              'File: $_fileName',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _CountChip(label: 'Rows', count: _rows.length),
                _CountChip(label: 'Valid', count: _validCount),
                _CountChip(label: 'Invalid', count: _invalidCount),
              ],
            ),
            const SizedBox(height: 16),
            if (_validCount > 0) ...[
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed:
                      _importing ? null : _importRows,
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
                        ? 'Importing and publishing...'
                        : 'Import valid rows to database',
                  ),
                ),
              ),
            ],
            if (_rows.isEmpty)
              const Text(
                'No bibliography rows were found below the header.',
              )
            else
              ..._rows.map(
                (row) => _ImportRowCard(row: row),
              ),
          ],
          const SizedBox(height: 24),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Safety: Book ID values are preserved. '
                'Existing internal record IDs are not changed. '
                'All rows are saved in one database transaction. '
                'If an error occurs during the database import, '
                'the transaction is rolled back. '
                'A GitHub or Android build failure does not undo '
                'a successful local database import.',
              ),
            ),
          ),
        ],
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

class _CountChip extends StatelessWidget {
  const _CountChip({
    required this.label,
    required this.count,
  });

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text('$label: $count'),
    );
  }
}

class _ImportRowCard extends StatelessWidget {
  const _ImportRowCard({required this.row});

  final _ImportRow row;

  @override
  Widget build(BuildContext context) {
    final valid = row.problems.isEmpty;

    final color = valid
        ? Colors.green
        : Theme.of(context).colorScheme.error;

    final title = row.fields['Translated title'] ?? '';

    return Card(
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.12),
          child: Text(row.excelRow.toString()),
        ),
        title: Text(
          title.isEmpty ? '(Untitled row)' : title,
        ),
        subtitle: Text('Book ID: ${row.bookId}'),
        trailing: Text(
          valid ? 'VALID' : 'INVALID',
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
          ),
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
                    padding: const EdgeInsets.symmetric(vertical: 4),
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
                ...row.problems.map(
                  (problem) => Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      problem,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
