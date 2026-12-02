
import 'package:excel_community/excel_community.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../data/catalog_database.dart';

class AdminExcelImportScreen extends StatefulWidget {
  const AdminExcelImportScreen({super.key});

  @override
  State<AdminExcelImportScreen> createState() =>
      _AdminExcelImportScreenState();
}

class _AdminExcelImportScreenState
    extends State<AdminExcelImportScreen> {
  bool _loading = false;
  String? _fileName;
  String? _error;
  List<_ImportRow> _rows = [];

  static const Map<String, List<String>> _aliases = {
    'bookId': [
      'Book ID',
      'BookID',
      'شناسه کتاب',
      'کد کتاب',
    ],
    'translatedTitle': [
      'Title',
      'Translated Title',
      'Title in Translation Language',
      'عنوان در زبان ترجمه',
      'عنوان ترجمه',
    ],
    'persianTitle': [
      'Persian Title',
      'Farsi Title',
      'عنوان فارسی',
    ],
    'author': [
      'Author',
      'Author / Compiler',
      'Author / Collector',
      'نویسنده',
      'نویسنده گردآورنده',
      'نویسنده / گردآورنده',
    ],
    'translator': [
      'Translator',
      'مترجم',
    ],
    'editor': [
      'Editor',
      'ویراستار',
    ],
    'publicationPlace': [
      'Publication Place',
      'Place of Publication',
      'محل نشر',
    ],
    'publisher': [
      'Publisher',
      'ناشر',
    ],
    'publicationYear': [
      'Publication Year',
      'Year',
      'سال انتشار',
    ],
    'pageCount': [
      'Page Count',
      'Pages',
      'Number of Pages',
      'تعداد صفحات',
      'تعداد صفحه',
    ],
    'isbn': [
      'ISBN',
      'شابک',
    ],
    'language': [
      'Language',
      'Book Language',
      'زبان کتاب',
    ],
    'subjects': [
      'Subjects',
      'موضوعات',
      'موضوع',
    ],
    'hashtags': [
      'Hashtags',
      'Hashtag',
      'هشتگ ها',
      'هشتگ‌ها',
      'هشتگ',
    ],
    'summary': [
      'Summary',
      'Book Summary',
      'Introduction',
      'خلاصه کتاب',
      'خلاصه',
    ],
  };

  Future<void> _selectFile() async {
    setState(() {
      _loading = true;
      _error = null;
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
        throw StateError('The selected file could not be read.');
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
          'Could not find a header row containing Book ID.',
        );
      }

      if (!headers.containsKey('translatedTitle')) {
        throw StateError(
          'The Excel file must contain the translated title column.',
        );
      }

      final currentBooks =
          await CatalogDatabase.instance.getBooks();

      final existingIds = currentBooks
          .map((book) =>
              (book.catalogId ?? '').trim().toUpperCase())
          .where((id) => id.isNotEmpty)
          .toSet();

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

        final bookId = field('bookId');
        final translatedTitle = field('translatedTitle');
        final problems = <String>[];

        if (bookId.isEmpty) {
          problems.add('Missing Book ID');
        }

        if (translatedTitle.isEmpty) {
          problems.add('Missing translated title');
        }

        final normalizedId = bookId.toUpperCase();

        if (normalizedId.isNotEmpty &&
            !seen.add(normalizedId)) {
          problems.add('Duplicate Book ID in this file');
        }

        final status = problems.isNotEmpty
            ? _RowStatus.invalid
            : existingIds.contains(normalizedId)
                ? _RowStatus.existing
                : _RowStatus.newRecord;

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

        parsed.add(
          _ImportRow(
            excelRow: i + 1,
            bookId: bookId,
            fields: fields,
            status: status,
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

  int _count(_RowStatus status) =>
      _rows.where((row) => row.status == status).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Excel Import Preview'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Read-only review of the Excel bibliography file. '
            'No records will be added, changed, or deleted '
            'in this phase.',
          ),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: _loading ? null : _selectFile,
              icon: const Icon(Icons.file_open),
              label: const Text('Select Excel File (.xlsx)'),
            ),
          ),
          if (_loading) ...[
            const SizedBox(height: 20),
            const LinearProgressIndicator(),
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
                _CountChip(
                  label: 'Rows',
                  count: _rows.length,
                ),
                _CountChip(
                  label: 'New',
                  count: _count(_RowStatus.newRecord),
                ),
                _CountChip(
                  label: 'Existing',
                  count: _count(_RowStatus.existing),
                ),
                _CountChip(
                  label: 'Invalid',
                  count: _count(_RowStatus.invalid),
                ),
              ],
            ),
            const SizedBox(height: 16),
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
                'Protection: Book ID and internal Record ID '
                'are never generated, renumbered, or modified. '
                'This screen only reads and classifies rows; '
                'it does not write to the database.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _RowStatus {
  newRecord,
  existing,
  invalid,
}

class _ImportRow {
  const _ImportRow({
    required this.excelRow,
    required this.bookId,
    required this.fields,
    required this.status,
    required this.problems,
  });

  final int excelRow;
  final String bookId;
  final Map<String, String> fields;
  final _RowStatus status;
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
    final color = switch (row.status) {
      _RowStatus.newRecord => Colors.green,
      _RowStatus.existing => Colors.blue,
      _RowStatus.invalid =>
        Theme.of(context).colorScheme.error,
    };

    final label = switch (row.status) {
      _RowStatus.newRecord => 'NEW',
      _RowStatus.existing => 'EXISTING',
      _RowStatus.invalid => 'INVALID',
    };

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
        subtitle: Text(
          'Book ID: ${row.bookId.isEmpty ? 'Missing' : row.bookId}',
        ),
        trailing: Text(
          label,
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
                    padding: const EdgeInsets.symmetric(
                      vertical: 4,
                    ),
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
