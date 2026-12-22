import 'dart:convert';
import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';

import '../data/catalog_database.dart';

/// Builds the JSON snapshot consumed by the Android application.
class CatalogWindowsSyncExportService {
  CatalogWindowsSyncExportService._();

  static Future<int> exportSnapshot() async {
    final db = await CatalogDatabase.instance.database;

    final rows = await db.rawQuery('''
      SELECT
        e.id AS id,
        e.catalog_id AS catalog_id,
        e.work_id AS work_id,
        e.language_code AS language_code,
        l.name AS language_name,
        e.title AS title,
        w.persian_title AS persian_title,
        e.translator AS translator,
        e.author AS author,
        e.editor AS editor,
        e.edition AS edition,
        e.printing_number AS printing_number,
        e.series AS series,
        e.volume_number AS volume_number,
        e.publisher AS publisher,
        e.publication_place AS publication_place,
        e.publication_year AS publication_year,
        e.page_count AS page_count,
        e.source_page AS source_page,
        e.isbn AS isbn,
        e.status AS status,
        e.sync_clear_fields AS sync_clear_fields,
        e.pdf_asset_path AS pdf_asset_path,
        e.pdf_remote_id AS pdf_remote_id,
        e.cover_image_path AS cover_image_path,
        e.summary_text AS summary_text,
        e.subjects AS subjects,
        e.subject_categories AS subject_categories,
        e.hashtags AS hashtags,
        e.audiobook_asset_path AS audiobook_asset_path
      FROM editions e
      LEFT JOIN works w ON w.id = e.work_id
      LEFT JOIN languages l ON l.code = e.language_code
      ORDER BY e.language_code COLLATE NOCASE, e.catalog_id COLLATE NOCASE
    ''');

    if (rows.isEmpty) {
      throw StateError('پایگاه داده ویندوز هیچ رکوردی برای همگام‌سازی ندارد.');
    }

    final seenBookIds = <String>{};
    final records = <Map<String, Object?>>[];

    String requiredText(Map<String, Object?> row, String column) {
      final value = row[column]?.toString().trim() ?? '';
      if (value.isEmpty) {
        final catalogId = row['catalog_id']?.toString() ?? '?';
        throw FormatException(
          'فیلد الزامی "$column" برای رکورد $catalogId خالی است.',
        );
      }
      return value;
    }

    for (final row in rows) {
      final id = requiredText(row, 'id');
      final catalogId = requiredText(row, 'catalog_id').toUpperCase();
      final workId = requiredText(row, 'work_id');
      final languageCode = requiredText(row, 'language_code');
      final title = requiredText(row, 'title');
      final rawLanguageName = row['language_name']?.toString().trim() ?? '';
      final languageName =
          rawLanguageName.isNotEmpty ? rawLanguageName : languageCode;

      if (!seenBookIds.add(catalogId)) {
        throw FormatException('Book ID تکراری در پایگاه داده: $catalogId');
      }

      records.add({
        'id': id,
        'catalogId': catalogId,
        'workId': workId,
        'languageCode': languageCode,
        'languageName': languageName,
        'title': title,
        'persianTitle': row['persian_title'],
        'translator': row['translator'],
        'author': row['author'],
        'editor': row['editor'],
        'edition': row['edition'],
        'printingNumber': row['printing_number'],
        'series': row['series'],
        'volumeNumber': row['volume_number'],
        'publisher': row['publisher'],
        'publicationPlace': row['publication_place'],
        'publicationYear': row['publication_year'],
        'pageCount': row['page_count'],
        'sourcePage': row['source_page'],
        'isbn': row['isbn'],
        'status': row['status']?.toString().trim().isNotEmpty == true
            ? row['status'].toString().trim()
            : 'active',
        'clearFields': row['sync_clear_fields'],
        'pdfAssetPath': row['pdf_asset_path'],
        'pdfRemoteId': row['pdf_remote_id'],
        'coverImagePath': row['cover_image_path'],
        'summaryText': row['summary_text'],
        'subjects': row['subjects'],
        'subjectCategories': row['subject_categories'],
        'hashtags': row['hashtags'],
        'audiobookAssetPath': row['audiobook_asset_path'],
      });
    }

    final snapshot = <String, Object?>{
      'schemaVersion': 1,
      'generatedAt': DateTime.now().toUtc().toIso8601String(),
      'records': records,
    };

    final json = const JsonEncoder.withIndent('  ').convert(snapshot);
    final savedPath = await FileSaver.instance.saveAs(
      name: 'catalog_windows_sync',
      bytes: Uint8List.fromList(utf8.encode(json)),
      fileExtension: 'json',
      mimeType: MimeType.text,
    );

    if (savedPath == null || savedPath.isEmpty) {
      throw StateError('ذخیره فایل همگام‌سازی لغو شد.');
    }

    return records.length;
  }
}
