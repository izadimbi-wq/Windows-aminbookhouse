
import 'dart:io';

import 'package:excel_community/excel.dart';

import '../data/catalog_database.dart';
import '../models/catalog_preview_report.dart';
import 'book_attachment_scanner.dart';
import 'book_id_validator.dart';

class CatalogPreviewService {
  CatalogPreviewService._();

  static Future<CatalogPreviewReport> preview({
    required File excelFile,
    required Directory attachmentRoot,
    Set<String> existingBookIds = const {},
    Set<String> existingLanguagePrefixes = const {},
    String sheetName = 'Bibliography',
  }) async {
    final errors = <String>[];
    final warnings = <String>[];

    final validIds = <String>[];
    final invalidIds = <String>[];
    final duplicateIds = <String>[];

    final detectedPrefixes = <String>{};
    final newPrefixes = <String>{};

    final attachmentCounts = <String, int>{};
    final missingFolders = <String>[];

    CatalogPreviewReport createReport({int total = 0}) {
      return CatalogPreviewReport(
        totalRecords: total,
        validBookIds: List.unmodifiable(validIds),
        invalidBookIds: List.unmodifiable(invalidIds),
        duplicateBookIds: List.unmodifiable(duplicateIds),
        detectedPrefixes: List.unmodifiable(
          detectedPrefixes.toList(),
        ),
        newPrefixes: List.unmodifiable(newPrefixes.toList()),
        warnings: List.unmodifiable(warnings),
        errors: List.unmodifiable(errors),
        attachmentCounts: Map.unmodifiable(attachmentCounts),
        missingAttachmentFolders:
            List.unmodifiable(missingFolders),
      );
    }

    if (!await excelFile.exists()) {
      errors.add('Excel file does not exist.');
      return createReport();
    }

    if (!await attachmentRoot.exists()) {
      errors.add('Attachment root directory does not exist.');
      return createReport();
    }

    // Read current Windows catalog without modifying it.
    final books = await CatalogDatabase.instance.getBooks();

    final databaseIds = <String>{
      ...existingBookIds.map(
        (id) => id.trim().toUpperCase(),
      ),
      for (final book in books)
        if (book.catalogId != null &&
            book.catalogId!.trim().isNotEmpty)
          book.catalogId!.trim().toUpperCase(),
    };

    final knownPrefixes = <String>{
      ...existingLanguagePrefixes.map(
        (prefix) => prefix.trim().toUpperCase(),
      ),
      for (final id in databaseIds)
        if (BookIdValidator.extractPrefix(id) != null)
          BookIdValidator.extractPrefix(id)!,
    };

    late Excel excel;

    try {
      excel = Excel.decodeBytes(
        await excelFile.readAsBytes(),
      );
    } catch (e) {
      errors.add('Cannot read Excel file: $e');
      return createReport();
    }

    if (!excel.tables.containsKey(sheetName)) {
      errors.add('Sheet not found: $sheetName');
      return createReport();
    }

    final sheet = excel.tables[sheetName]!;

    if (sheet.rows.isEmpty) {
      warnings.add('Excel sheet is empty.');
      return createReport();
    }

    final headers = sheet.rows.first.map((cell) {
      return cell?.value?.toString().trim().toLowerCase() ?? '';
    }).toList();

    final idColumn = headers.indexWhere(
      (header) =>
          header == 'book id' ||
          header == 'bookid' ||
          header == 'شناسه کتاب',
    );

    if (idColumn < 0) {
      errors.add('Book ID column was not found.');
      return createReport();
    }

    final seen = <String>{};
    var total = 0;

    for (var rowIndex = 1;
        rowIndex < sheet.rows.length;
        rowIndex++) {
      final row = sheet.rows[rowIndex];

      final empty = row.every(
        (cell) =>
            cell?.value == null ||
            cell!.value.toString().trim().isEmpty,
      );

      if (empty) continue;

      total++;

      final rawId = idColumn < row.length
          ? row[idColumn]?.value?.toString().trim()
          : null;

      final bookId = BookIdValidator.normalize(rawId);

      if (bookId == null) {
        invalidIds.add(
          rawId == null || rawId.isEmpty
              ? 'Row ${rowIndex + 1}: empty Book ID'
              : 'Row ${rowIndex + 1}: $rawId',
        );
        continue;
      }

      // Only duplicate IDs inside this Excel file are rejected.
      if (!seen.add(bookId)) {
        duplicateIds.add(bookId);
        continue;
      }

      // Existing database records are valid update candidates.
      validIds.add(bookId);

      final prefix = BookIdValidator.extractPrefix(bookId);

      if (prefix == null) {
        invalidIds.add(
          'Row ${rowIndex + 1}: invalid language prefix',
        );
        validIds.remove(bookId);
        continue;
      }

      detectedPrefixes.add(prefix);

      if (!knownPrefixes.contains(prefix)) {
        newPrefixes.add(prefix);
      }
    }

    final scans = await BookAttachmentScanner.scanAll(
      rootDirectory: attachmentRoot,
      bookIds: validIds,
    );

    for (final scan in scans) {
      attachmentCounts[scan.bookId] = scan.totalFiles;

      if (!await Directory(scan.folderPath).exists()) {
        missingFolders.add(scan.bookId);
      }

      warnings.addAll(
        scan.warnings.map(
          (warning) => '${scan.bookId}: $warning',
        ),
      );
    }

    return createReport(total: total);
  }
}
