
import 'dart:io';

import 'package:excel_community/excel.dart';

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

    if (!await excelFile.exists()) {
      errors.add('Excel file does not exist.');

      return _report(
        total: 0,
        valid: validIds,
        invalid: invalidIds,
        duplicates: duplicateIds,
        prefixes: detectedPrefixes,
        newPrefixes: newPrefixes,
        warnings: warnings,
        errors: errors,
        attachmentCounts: attachmentCounts,
        missingFolders: missingFolders,
      );
    }

    late Excel excel;

    try {
      final bytes = await excelFile.readAsBytes();
      excel = Excel.decodeBytes(bytes);
    } catch (e) {
      errors.add('Cannot read Excel file: $e');

      return _report(
        total: 0,
        valid: validIds,
        invalid: invalidIds,
        duplicates: duplicateIds,
        prefixes: detectedPrefixes,
        newPrefixes: newPrefixes,
        warnings: warnings,
        errors: errors,
        attachmentCounts: attachmentCounts,
        missingFolders: missingFolders,
      );
    }

    if (!excel.tables.containsKey(sheetName)) {
      errors.add('Sheet not found: $sheetName');

      return _report(
        total: 0,
        valid: validIds,
        invalid: invalidIds,
        duplicates: duplicateIds,
        prefixes: detectedPrefixes,
        newPrefixes: newPrefixes,
        warnings: warnings,
        errors: errors,
        attachmentCounts: attachmentCounts,
        missingFolders: missingFolders,
      );
    }

    final sheet = excel.tables[sheetName]!;
    if (sheet.rows.isEmpty) {
      warnings.add('Excel sheet is empty.');
    }

    final headers = sheet.rows.first.map((cell) {
      return cell?.value?.toString().trim().toLowerCase() ?? '';
    }).toList();

    final bookIdColumn = headers.indexWhere(
      (header) =>
          header == 'book id' ||
          header == 'bookid' ||
          header == 'شناسه کتاب',
    );

    if (bookIdColumn < 0) {
      errors.add('Book ID column was not found.');
      return _report(
        total: 0,
        valid: validIds,
        invalid: invalidIds,
        duplicates: duplicateIds,
        prefixes: detectedPrefixes,
        newPrefixes: newPrefixes,
        warnings: warnings,
        errors: errors,
        attachmentCounts: attachmentCounts,
        missingFolders: missingFolders,
      );
    }

    final seen = <String>{};
    var total = 0;

    for (var rowIndex = 1;
        rowIndex < sheet.rows.length;
        rowIndex++) {
      final row = sheet.rows[rowIndex];

      if (row.every((cell) =>
          cell?.value == null ||
          cell!.value.toString().trim().isEmpty)) {
        continue;
      }

      total++;

      final rawId = bookIdColumn < row.length
          ? row[bookIdColumn]?.value?.toString().trim()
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

      if (!seen.add(bookId) ||
          existingBookIds.contains(bookId)) {
        duplicateIds.add(bookId);
        continue;
      }

      validIds.add(bookId);

      final prefix = BookIdValidator.extractPrefix(bookId)!;
      detectedPrefixes.add(prefix);

      if (!existingLanguagePrefixes.contains(prefix)) {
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

    return _report(
      total: total,
      valid: validIds,
      invalid: invalidIds,
      duplicates: duplicateIds,
      prefixes: detectedPrefixes,
      newPrefixes: newPrefixes,
      warnings: warnings,
      errors: errors,
      attachmentCounts: attachmentCounts,
      missingFolders: missingFolders,
    );
  }

  static CatalogPreviewReport _report({
    required int total,
    required List<String> valid,
    required List<String> invalid,
    required List<String> duplicates,
    required Set<String> prefixes,
    required Set<String> newPrefixes,
    required List<String> warnings,
    required List<String> errors,
    required Map<String, int> attachmentCounts,
    required List<String> missingFolders,
  }) {
    return CatalogPreviewReport(
      totalRecords: total,
      validBookIds: List.unmodifiable(valid),
      invalidBookIds: List.unmodifiable(invalid),
      duplicateBookIds: List.unmodifiable(duplicates),
      detectedPrefixes: List.unmodifiable(prefixes.toList()),
      newPrefixes: List.unmodifiable(newPrefixes.toList()),
      warnings: List.unmodifiable(warnings),
      errors: List.unmodifiable(errors),
      attachmentCounts: Map.unmodifiable(attachmentCounts),
      missingAttachmentFolders: List.unmodifiable(missingFolders),
    );
  }
}
