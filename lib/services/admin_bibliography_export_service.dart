import 'dart:typed_data';

import 'package:excel_community/excel_community.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

import '../data/catalog_database.dart';

/// Administrative bibliography export.
///
/// This service is intentionally separate from CatalogExportService.
/// It uses the official import workbook as its export template.
class AdminBibliographyExportService {
  static const String _templateAsset =
      'Aminbookhouse_Bibliographical_Import.xlsx';

  static const String _sheetName = 'Bibliography';

  static const Map<String, List<String>> _headerAliases = {
    'recordId': ['Record ID', 'Record Id', 'شناسه رکورد'],
    'bookId': ['Book ID', 'Book id', 'BookID', 'شناسه کتاب', 'کد کتاب'],
    'translatedTitle': [
      'Title',
      'Translated Title',
      'Title in Translation Language',
      'عنوان در زبان ترجمه',
      'عنوان ترجمه',
    ],
    'persianTitle': ['Persian Title', 'Farsi Title', 'عنوان فارسی'],
    'author': [
      'Author',
      'Author / Compiler',
      'Author / Collector',
      'نویسنده',
      'نویسنده گردآورنده',
      'نویسنده / گردآورنده',
    ],
    'translator': ['Translator', 'مترجم'],
    'editor': ['Editor', 'ویراستار'],
    'edition': ['Edition', 'ویرایش'],
    'printingNumber': ['Printing Number', 'Print Number', 'نوبت چاپ'],
    'series': ['Series', 'Froost', 'فروست'],
    'volumeNumber': ['Volume Number', 'Volume', 'شماره جلد'],
    'publisher': ['Publisher', 'ناشر'],
    'publicationPlace': [
      'Publication Place',
      'Place of Publication',
      'محل نشر',
    ],
    'publicationYear': ['Publication Year', 'Year', 'سال انتشار'],
    'pageCount': [
      'Page Count',
      'Pages',
      'Number of Pages',
      'تعداد صفحات',
      'تعداد صفحه',
    ],
    'isbn': ['ISBN', 'شابک', 'شابک (ISBN)'],
    'language': ['Language', 'Book Language', 'زبان کتاب'],
    'languageCode': ['Language Code', 'languageCode', 'کد زبان'],
    'subjects': ['Subjects', 'موضوعات', 'موضوع'],
        'subjectCategories': [
      'SubjectCategory',
      'Subject Categories',
      'Subject Category',
    ],
    'hashtags': [
      'Hashtags',
      'Hashtag',
      'هشتگ ها',
      'هشتگ‌ها',
      'هشتگ',
      'Keywords',
      'Keyword',
      'کلیدواژه‌ها',
      'کلیدواژه ها',
    ],
    'summary': [
      'Summary',
      'Book Summary',
      'Introduction',
      'خلاصه کتاب',
      'خلاصه',
    ],
    'workId': ['Work ID', 'WorkId', 'workId', 'شناسه اثر اصلی'],
    'pdfAssetPath': ['PDF Asset Path', 'pdfAssetPath', 'مسیر فایل PDF'],
    'pdfRemoteId': ['PDF Remote ID', 'pdfRemoteId', 'شناسه PDF آنلاین'],
    'coverImagePath': [
      'Cover Image Path',
      'coverImagePath',
      'مسیر تصویر جلد',
    ],
    'audiobookAssetPath': ['Audiobook Attachment Path','Audiobook Asset Path','Audio Path','مسیر پیوست صوتی','مسیر فایل صوتی',],
    'status': ['Status', 'status', 'وضعیت'],
    'sourcePage': ['Source Page', 'sourcePage', 'صفحه منبع'],
    'clearFields': [
      'Clear Fields', 'clearFields', 'clearfield',
      'پاک کردن فیلدها', 'پاکسازی فیلدها', 'فیلدهای قابل پاکسازی',
      'کلیرفیلد', 'پاک کردن فیلد',
    ],
  };

  static String _normalise(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll('ي', 'ی')
        .replaceAll('ك', 'ک')
        .replaceAll(RegExp(r'[\s_\-./\\()،,:;؛؟]+'), '');
  }

  static String _cellText(Data? cell) {
    return cell?.value?.toString().trim() ?? '';
  }

  static String? _fieldForHeader(String header) {
    final normalized = _normalise(header);

    for (final entry in _headerAliases.entries) {
      for (final alias in entry.value) {
        if (_normalise(alias) == normalized) {
          return entry.key;
        }
      }
    }

    return null;
  }

  static Future<void> _ensureOptionalColumns(Database db) async {
    final info = await db.rawQuery('PRAGMA table_info(editions)');

    final existing = info.map((row) => row['name'] as String).toSet();

    const optionalColumns = <String, String>{
     'isbn': 'TEXT',
     'edition': 'TEXT',
     'printing_number': 'TEXT',
     'series': 'TEXT',
     'volume_number': 'TEXT',
     'status': 'TEXT',
     'audiobook_asset_path': 'TEXT',
     'subject_categories': 'TEXT',
};

    for (final entry in optionalColumns.entries) {
      if (existing.contains(entry.key)) continue;

      await db.execute(
        'ALTER TABLE editions ADD COLUMN ${entry.key} ${entry.value}',
      );
    }
  }

  /// Exports matching bibliography records using the official workbook.
  ///
  /// All filters are optional and combined with AND. Language searches both
  /// the language display name and its stored language code.
  ///
  /// The original four parameters remain unchanged for compatibility with
  /// existing callers. The additional filters can be passed by the updated
  /// administrative export screen.
  static Future<int> exportAll({
    String translatedTitle = '',
    String persianTitle = '',
    String subjects = '',
    String hashtags = '',
    String bookId = '',
    String language = '',
    String author = '',
    String publisher = '',
  }) async {
    final db = await CatalogDatabase.instance.database;

    await _ensureOptionalColumns(db);

    final conditions = <String>[];
    final arguments = <Object?>[];

    void addFilter(String column, String value) {
      final query = value.trim();
      if (query.isEmpty) return;

      conditions.add("LOWER(COALESCE($column, '')) LIKE ?");
      arguments.add('%${query.toLowerCase()}%');
    }

    void addLanguageFilter(String value) {
      final query = value.trim();
      if (query.isEmpty) return;

      conditions.add(
        "(LOWER(COALESCE(l.name, '')) LIKE ? "
        "OR LOWER(COALESCE(e.language_code, '')) LIKE ?)",
      );
      final pattern = '%${query.toLowerCase()}%';
      arguments
        ..add(pattern)
        ..add(pattern);
    }

    addFilter('e.title', translatedTitle);
    addFilter('w.persian_title', persianTitle);
    addFilter('e.subjects', subjects);
    addFilter('e.hashtags', hashtags);

    // Additional administrative filters.
    addFilter('e.catalog_id', bookId);
    addLanguageFilter(language);
    addFilter('e.author', author);
    addFilter('e.publisher', publisher);

    final whereClause =
        conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';

    final rows = await db.rawQuery('''
      SELECT
        e.id AS record_id,
        e.catalog_id AS book_id,
        e.title AS translated_title,
        w.persian_title AS persian_title,
        e.author AS author,
        e.translator AS translator,
        e.editor AS editor,
        e.edition AS edition,
        e.printing_number AS printing_number,
        e.series AS series,
        e.volume_number AS volume_number,
        e.publisher AS publisher,
        e.publication_place AS publication_place,
        e.publication_year AS publication_year,
        e.page_count AS page_count,
        e.isbn AS isbn,
        l.name AS language_name,
        e.language_code AS language_code,
        e.subjects AS subjects,
        e.subject_categories AS subject_categories,
        e.hashtags AS hashtags,
        e.summary_text AS summary_text,
        e.work_id AS work_id,
        e.pdf_asset_path AS pdf_asset_path,
        e.pdf_remote_id AS pdf_remote_id,
        e.cover_image_path AS cover_image_path,
        e.audiobook_asset_path AS audiobook_asset_path,
        e.status AS status,
        e.source_page AS source_page
      FROM editions e
      LEFT JOIN works w ON w.id = e.work_id
      LEFT JOIN languages l ON l.code = e.language_code
      $whereClause
      ORDER BY
        e.language_code COLLATE NOCASE,
        e.catalog_id COLLATE NOCASE
    ''', arguments);

    if (rows.isEmpty) {
      throw StateError(
        'هیچ رکوردی با فیلترهای انتخاب‌شده پیدا نشد.',
      );
    }

    final templateData = await rootBundle.load(_templateAsset);

    final templateBytes = templateData.buffer.asUint8List(
      templateData.offsetInBytes,
      templateData.lengthInBytes,
    );

    final excel = Excel.decodeBytes(templateBytes);

    if (!excel.tables.containsKey(_sheetName)) {
      throw StateError('برگه $_sheetName در قالب اصلی اکسل پیدا نشد.');
    }

    final sheet = excel.tables[_sheetName]!;

    var headerIndex = -1;
    final headerColumns = <String, int>{};

    for (var rowIndex = 0; rowIndex < sheet.rows.length; rowIndex++) {
      final candidate = <String, int>{};
      final row = sheet.rows[rowIndex];

      for (var columnIndex = 0; columnIndex < row.length; columnIndex++) {
        final header = _cellText(row[columnIndex]);
        if (header.isNotEmpty) candidate[header] = columnIndex;
      }

      final detected = <String, int>{};
      for (final entry in candidate.entries) {
        final field = _fieldForHeader(entry.key);
        if (field != null) detected[field] = entry.value;
      }

      if (detected.containsKey('bookId') &&
          detected.containsKey('translatedTitle')) {
        headerIndex = rowIndex;
        headerColumns.addAll(detected);
        break;
      }
    }

    if (headerIndex < 0) {
      throw StateError(
        'ردیف عنوان ستون‌ها در قالب اصلی اکسل معتبر نیست.',
      );
    }

    // Older copies of the workbook remain compatible: add the four new
    // edition-level columns when exporting if the template predates them.
    var nextColumn = headerColumns.values.fold<int>(
      -1,
      (current, value) => value > current ? value : current,
    ) + 1;
    const generatedHeaders = <String, String>{
      'edition': 'Edition',
      'printingNumber': 'Printing Number',
      'series': 'Series',
      'volumeNumber': 'Volume Number',
    };
    for (final entry in generatedHeaders.entries) {
      if (headerColumns.containsKey(entry.key)) continue;
      sheet
          .cell(CellIndex.indexByColumnRow(
            columnIndex: nextColumn,
            rowIndex: headerIndex,
          ))
          .value = TextCellValue(entry.value);
      headerColumns[entry.key] = nextColumn;
      nextColumn++;
    }

    while (sheet.maxRows > headerIndex + 1) {
      sheet.removeRow(headerIndex + 1);
    }

    Object? valueFor(Map<String, Object?> row, String field) {
      switch (field) {
        case 'recordId':
          return row['record_id'];
        case 'bookId':
          return row['book_id'];
        case 'translatedTitle':
          return row['translated_title'];
        case 'persianTitle':
          return row['persian_title'];
        case 'author':
          return row['author'];
        case 'translator':
          return row['translator'];
        case 'editor':
          return row['editor'];
        case 'edition':
          return row['edition'];
        case 'printingNumber':
          return row['printing_number'];
        case 'series':
          return row['series'];
        case 'volumeNumber':
          return row['volume_number'];
        case 'publisher':
          return row['publisher'];
        case 'publicationPlace':
          return row['publication_place'];
        case 'publicationYear':
          return row['publication_year'];
        case 'pageCount':
          return row['page_count'];
        case 'isbn':
          return row['isbn'];
        case 'language':
          return row['language_name'];
        case 'languageCode':
          return row['language_code'];
        case 'subjects':
          return row['subjects'];
        case 'subjectCategories':
          return row['subject_categories'];
        case 'hashtags':
          return row['hashtags'];
        case 'summary':
          return row['summary_text'];
        case 'workId':
          return row['work_id'];
        case 'pdfAssetPath':
          return row['pdf_asset_path'];
        case 'pdfRemoteId':
          return row['pdf_remote_id'];
        case 'coverImagePath':
          return row['cover_image_path'];
        case 'audiobookAssetPath':
          return row['audiobook_asset_path'];
        case 'status':
          return row['status'];
        case 'sourcePage':
          return row['source_page'];
        case 'clearFields':
          return '';
        default:
          return '';
      }
    }

    final maxColumn = headerColumns.values.reduce(
      (a, b) => a > b ? a : b,
    );
    final orderedFields = List<String?>.filled(maxColumn + 1, null);

    for (final entry in headerColumns.entries) {
      orderedFields[entry.value] = entry.key;
    }

    for (final row in rows) {
      final values = <CellValue>[];

      for (final field in orderedFields) {
        final value = field == null ? '' : valueFor(row, field);

        if (value is int) {
          values.add(IntCellValue(value));
        } else if (value is double) {
          values.add(DoubleCellValue(value));
        } else {
          values.add(TextCellValue(value?.toString() ?? ''));
        }
      }

      sheet.appendRow(values);
    }

    sheet.clearAutoFilter();
    sheet.setAutoFilter(
      CellIndex.indexByColumnRow(
        columnIndex: 0,
        rowIndex: headerIndex,
      ),
      CellIndex.indexByColumnRow(
        columnIndex: orderedFields.length - 1,
        rowIndex: headerIndex + rows.length,
      ),
    );

    final encoded = excel.encode();

    if (encoded == null) {
      throw StateError('ساخت فایل اکسل ناموفق بود.');
    }

    await FileSaver.instance.saveAs(
      name: 'Aminbookhouse_Bibliography_Export',
      bytes: Uint8List.fromList(encoded),
      fileExtension: 'xlsx',
      mimeType: MimeType.microsoftExcel,
    );

    return rows.length;
  }
}
