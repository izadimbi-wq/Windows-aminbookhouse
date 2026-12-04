
import 'dart:typed_data';

import 'package:excel_community/excel_community.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

import '../data/catalog_database.dart';

class AdminExcelExportScreen extends StatefulWidget {
  const AdminExcelExportScreen({super.key});

  @override
  State<AdminExcelExportScreen> createState() =>
      _AdminExcelExportScreenState();
}

class _AdminExcelExportScreenState
    extends State<AdminExcelExportScreen> {
  bool _loading = false;
  String? _error;
  String? _message;
  int? _recordCount;

  final TextEditingController _translatedTitleFilter =
      TextEditingController();

  final TextEditingController _persianTitleFilter =
      TextEditingController();

  final TextEditingController _subjectsFilter =
      TextEditingController();

  final TextEditingController _hashtagsFilter =
      TextEditingController();

  void _clearFilters() {
    _translatedTitleFilter.clear();
    _persianTitleFilter.clear();
    _subjectsFilter.clear();
    _hashtagsFilter.clear();

    setState(() {
      _error = null;
      _message = null;
      _recordCount = null;
    });
  }

  Future<void> _exportAllRecords() async {
    setState(() {
      _loading = true;
      _error = null;
      _message = null;
      _recordCount = null;
    });

    try {
      final db = await CatalogDatabase.instance.database;

      await _ensureExportColumns(db);

      final conditions = <String>[];
      final arguments = <Object?>[];

      void addFilter(String column, String value) {
        final cleaned = value.trim();

        if (cleaned.isEmpty) return;

        conditions.add('$column LIKE ?');
        arguments.add('%$cleaned%');
      }

      addFilter('e.title', _translatedTitleFilter.text);
      addFilter('w.persian_title', _persianTitleFilter.text);
      addFilter('e.subjects', _subjectsFilter.text);
      addFilter('e.hashtags', _hashtagsFilter.text);

      final whereClause = conditions.isEmpty
          ? ''
          : 'WHERE ${conditions.join(' AND ')}';

      final rows = await db.rawQuery('''
        SELECT
          e.id AS record_id,
          e.catalog_id AS book_id,
          e.title AS translated_title,
          w.persian_title AS persian_title,
          e.author AS author,
          e.translator AS translator,
          e.editor AS editor,
          e.publisher AS publisher,
          e.publication_place AS publication_place,
          e.publication_year AS publication_year,
          e.page_count AS page_count,
          e.isbn AS isbn,
          l.name AS language_name,
          e.language_code AS language_code,
          e.subjects AS subjects,
          e.hashtags AS hashtags,
          e.summary_text AS summary,
          e.work_id AS work_id,
          e.pdf_asset_path AS pdf_asset_path,
          e.pdf_remote_id AS pdf_remote_id,
          e.cover_image_path AS cover_image_path,
          e.status AS status,
          e.source_page AS source_page
        FROM editions e
        LEFT JOIN works w ON w.id = e.work_id
        LEFT JOIN languages l ON l.code = e.language_code
        $whereClause
        ORDER BY e.language_code COLLATE NOCASE,
                 e.catalog_id COLLATE NOCASE,
                 e.title COLLATE NOCASE
      ''', arguments);

      if (rows.isEmpty) {
        throw StateError(
          'No bibliography records were found.',
        );
      }

      final workbook = Excel.createExcel();

      final defaultSheet = workbook.getDefaultSheet();

      if (defaultSheet != null &&
          defaultSheet != 'Bibliography') {
        workbook.rename(defaultSheet, 'Bibliography');
      }

      final sheet = workbook['Bibliography'];

      // Keep the existing 23-column Persian export structure.
      final headers = <String>[
        'شناسه رکورد',
        'شناسه کتاب',
        'عنوان در زبان ترجمه',
        'عنوان فارسی',
        'نویسنده / گردآورنده',
        'مترجم',
        'ویراستار',
        'ناشر',
        'محل نشر',
        'سال انتشار',
        'تعداد صفحات',
        'شابک',
        'زبان کتاب',
        'کد زبان',
        'موضوعات',
        'هشتگ‌ها',
        'خلاصه کتاب',
        'شناسه اثر اصلی',
        'مسیر فایل PDF',
        'شناسه PDF آنلاین',
        'مسیر تصویر جلد',
        'وضعیت',
        'صفحه منبع',
      ];

      sheet.appendRow(
        headers.map((value) => TextCellValue(value)).toList(),
      );

      for (final row in rows) {
        sheet.appendRow([
          _cell(row['record_id']),
          _cell(row['book_id']),
          _cell(row['translated_title']),
          _cell(row['persian_title']),
          _cell(row['author']),
          _cell(row['translator']),
          _cell(row['editor']),
          _cell(row['publisher']),
          _cell(row['publication_place']),
          _cell(row['publication_year']),
          _cell(row['page_count']),
          _cell(row['isbn']),
          _cell(row['language_name']),
          _cell(row['language_code']),
          _cell(_normaliseSubjects(row['subjects'])),
          _cell(_normaliseHashtags(row['hashtags'])),
          _cell(row['summary']),
          _cell(row['work_id']),
          _cell(row['pdf_asset_path']),
          _cell(row['pdf_remote_id']),
          _cell(row['cover_image_path']),
          _cell(row['status']),
          _cell(row['source_page']),
        ]);
      }

      final bytes = workbook.encode();

      if (bytes == null || bytes.isEmpty) {
        throw StateError('Excel file generation failed.');
      }

      final now = DateTime.now();

      final stamp = now.year.toString() +
          now.month.toString().padLeft(2, '0') +
          now.day.toString().padLeft(2, '0') +
          '_' +
          now.hour.toString().padLeft(2, '0') +
          now.minute.toString().padLeft(2, '0');

      final fileName = 'Aminbookhouse_Bibliography_' + stamp;

      await FileSaver.instance.saveFile(
        name: fileName,
        bytes: Uint8List.fromList(bytes),
        fileExtension: 'xlsx',
        mimeType: MimeType.microsoftExcel,
      );

      if (!mounted) return;

      setState(() {
        _recordCount = rows.length;
        _message = 'Excel export completed: ' +
            fileName +
            '.xlsx';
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

  Future<void> _ensureExportColumns(
    DatabaseExecutor db,
  ) async {
    final info = await db.rawQuery(
      'PRAGMA table_info(editions)',
    );

    final existing = info
        .map((row) => row['name'] as String)
        .toSet();

    const required = <String, String>{
      'isbn': 'TEXT',
      'hashtags': 'TEXT',
      'status': 'TEXT',
    };

    for (final entry in required.entries) {
      if (existing.contains(entry.key)) continue;

      await db.execute(
        'ALTER TABLE editions ADD COLUMN ' +
            entry.key +
            ' ' +
            entry.value,
      );
    }
  }

  String _normaliseSubjects(Object? value) {
    final raw = value?.toString() ?? '';

    final seen = <String>{};
    final result = <String>[];

    for (final item in raw.split(RegExp(r'[,،;؛|\n]+'))) {
      final cleaned = item.trim();

      if (cleaned.isEmpty) continue;

      if (seen.add(cleaned.toLowerCase())) {
        result.add(cleaned);
      }
    }

    return result.join(', ');
  }

  String _normaliseHashtags(Object? value) {
    final raw = value?.toString() ?? '';

    final seen = <String>{};
    final result = <String>[];

    for (final item in raw.split(RegExp(r'[\s,،;؛|]+'))) {
      var cleaned = item.trim();

      if (cleaned.startsWith('#')) {
        cleaned = cleaned.substring(1);
      }

      if (cleaned.isEmpty) continue;

      if (seen.add(cleaned.toLowerCase())) {
        result.add('#$cleaned');
      }
    }

    return result.join(' ');
  }

  TextCellValue _cell(Object? value) {
    if (value == null) return TextCellValue('');

    return TextCellValue(value.toString());
  }

  @override
  void dispose() {
    _translatedTitleFilter.dispose();
    _persianTitleFilter.dispose();
    _subjectsFilter.dispose();
    _hashtagsFilter.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Excel Export'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Export the local bibliography to an editable Excel workbook. '
            'Leave all filters empty to export every record.',
            style: Theme.of(context).textTheme.titleMedium,
          ),

          const SizedBox(height: 12),

          const Text(
            'Export filters',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          TextField(
            controller: _translatedTitleFilter,
            decoration: const InputDecoration(
              labelText: 'Translated title',
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 10),

          TextField(
            controller: _persianTitleFilter,
            decoration: const InputDecoration(
              labelText: 'Persian title (عنوان فارسی)',
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 10),

          TextField(
            controller: _subjectsFilter,
            decoration: const InputDecoration(
              labelText: 'Subjects',
              hintText: 'Enter a subject or part of a subject',
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 10),

          TextField(
            controller: _hashtagsFilter,
            decoration: const InputDecoration(
              labelText: 'Hashtags',
              hintText: 'Enter a hashtag, with or without #',
              border: OutlineInputBorder(),
            ),
          ),

          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _clearFilters,
              icon: const Icon(Icons.clear),
              label: const Text('Clear filters'),
            ),
          ),

          const SizedBox(height: 12),

          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Export contents',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text('• Records matching the selected filters'),
                  Text('• Persian column headings'),
                  Text('• Book ID and internal Record ID'),
                  Text('• Subjects and Hashtags'),
                  Text('• Publication details'),
                  Text('• Summary and technical fields'),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Important: Keep Book ID and Record ID unchanged. '
                'Empty cells preserve existing values during re-import. '
                'Intentional field clearing requires the clearFields '
                'instruction. Record deletion is not performed by this process.',
              ),
            ),
          ),

          const SizedBox(height: 20),

          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed:
                  _loading ? null : _exportAllRecords,
              icon: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(
                      Icons.file_download_outlined,
                    ),
              label: Text(
                _loading
                    ? 'Preparing Excel...'
                    : 'Export matching records to Excel',
              ),
            ),
          ),

          if (_loading) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(),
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

          if (_recordCount != null) ...[
            const SizedBox(height: 8),
            Text(
              'Exported records: ' +
                  _recordCount.toString(),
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
        ],
      ),
    );
  }
}
