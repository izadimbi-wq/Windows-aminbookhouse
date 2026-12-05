import 'dart:typed_data';

import 'package:excel_community/excel_community.dart';
import 'package:file_saver/file_saver.dart';
import 'package:sqflite/sqflite.dart';

import '../data/catalog_database.dart';

/// Full administrative bibliography export.
/// The public search-results export remains intentionally unchanged.
class AdminBibliographyExportService {
  static const List<String> _headers = [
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

  static String _text(Object? value) => value?.toString().trim() ?? '';

  static Future<void> _ensureOptionalColumns(Database db) async {
    final info = await db.rawQuery('PRAGMA table_info(editions)');
    final existing = info.map((row) => row['name'] as String).toSet();
    const optionalColumns = <String, String>{
      'isbn': 'TEXT',
      'status': 'TEXT',
    };
    for (final entry in optionalColumns.entries) {
      if (existing.contains(entry.key)) continue;
      await db.execute(
        'ALTER TABLE editions ADD COLUMN ${entry.key} ${entry.value}',
      );
    }
  }

  static Future<void> exportAll() async {
    final db = await CatalogDatabase.instance.database;
    await _ensureOptionalColumns(db);

    final rows = await db.rawQuery('''
      SELECT
        e.id AS record_id,
        e.catalog_id AS book_id,
        e.title AS translated_title,
        w.persian_title AS persian_title,
        e.author,
        e.translator,
        e.editor,
        e.publisher,
        e.publication_place,
        e.publication_year,
        e.page_count,
        e.isbn,
        l.name AS language_name,
        e.language_code,
        e.subjects,
        e.hashtags,
        e.summary_text,
        e.work_id,
        e.pdf_asset_path,
        e.pdf_remote_id,
        e.cover_image_path,
        e.status,
        e.source_page
      FROM editions e
      LEFT JOIN works w ON w.id = e.work_id
      LEFT JOIN languages l ON l.code = e.language_code
      ORDER BY e.language_code COLLATE NOCASE, e.catalog_id COLLATE NOCASE
    ''');

    if (rows.isEmpty) {
      throw StateError('هیچ رکوردی برای خروجی گرفتن وجود ندارد.');
    }

    final excel = Excel.createExcel();
    excel.rename('Sheet1', 'کتابشناسی');
    final sheet = excel['کتابشناسی'];
    sheet.appendRow(_headers.map(TextCellValue.new).toList());

    final headerStyle = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      backgroundColorHex: ExcelColor.fromHexString('#17324D'),
      textWrapping: TextWrapping.WrapText,
      verticalAlign: VerticalAlign.Center,
      horizontalAlign: HorizontalAlign.Center,
    );
    final bodyStyle = CellStyle(
      textWrapping: TextWrapping.WrapText,
      verticalAlign: VerticalAlign.Center,
      horizontalAlign: HorizontalAlign.Right,
    );

    for (var column = 0; column < _headers.length; column++) {
      sheet.cell(CellIndex.indexByColumnRow(
        columnIndex: column,
        rowIndex: 0,
      )).cellStyle = headerStyle;
    }
    sheet.setRowHeight(0, 38);

    for (var index = 0; index < rows.length; index++) {
      final row = rows[index];
      final values = <Object?>[
        row['record_id'],
        row['book_id'],
        row['translated_title'],
        row['persian_title'],
        row['author'],
        row['translator'],
        row['editor'],
        row['publisher'],
        row['publication_place'],
        row['publication_year'],
        row['page_count'],
        row['isbn'],
        row['language_name'],
        row['language_code'],
        row['subjects'],
        row['hashtags'],
        row['summary_text'],
        row['work_id'],
        row['pdf_asset_path'],
        row['pdf_remote_id'],
        row['cover_image_path'],
        row['status'],
        row['source_page'],
      ];

      sheet.appendRow(values.map((value) {
        if (value is int) return IntCellValue(value);
        if (value is double) return DoubleCellValue(value);
        return TextCellValue(_text(value));
      }).toList());

      final rowIndex = index + 1;
      sheet.setRowHeight(rowIndex, 32);
      for (var column = 0; column < _headers.length; column++) {
        sheet.cell(CellIndex.indexByColumnRow(
          columnIndex: column,
          rowIndex: rowIndex,
        )).cellStyle = bodyStyle;
      }
    }

    const widths = <double>[
      30, 18, 38, 32, 28, 25, 22, 25, 22, 16, 14, 22,
      20, 13, 35, 35, 48, 34, 42, 24, 42, 18, 14,
    ];
    for (var column = 0; column < widths.length; column++) {
      sheet.setColumnWidth(column, widths[column]);
    }

    sheet.frozenRows = 1;
    sheet.setAutoFilter(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0),
      CellIndex.indexByColumnRow(
        columnIndex: _headers.length - 1,
        rowIndex: rows.length,
      ),
    );

    final bytes = excel.encode();
    if (bytes == null) {
      throw StateError('ساخت فایل اکسل ناموفق بود.');
    }

    await FileSaver.instance.saveAs(
      name: 'Aminbookhouse_Bibliography_Export',
      bytes: Uint8List.fromList(bytes),
      fileExtension: 'xlsx',
      mimeType: MimeType.microsoftExcel,
    );
  }
}
