
import 'dart:io';

class BookAttachmentScanResult {
  final String bookId;
  final String folderPath;
  final Map<String, List<String>> filesByCategory;
  final List<String> warnings;

  const BookAttachmentScanResult({
    required this.bookId,
    required this.folderPath,
    required this.filesByCategory,
    required this.warnings,
  });

  int get totalFiles {
    return filesByCategory.values.fold(
      0,
      (total, files) => total + files.length,
    );
  }

  int get totalCategories {
    return filesByCategory.values
        .where((files) => files.isNotEmpty)
        .length;
  }
}

class BookAttachmentScanner {
  BookAttachmentScanner._();

  static const List<String> categories = [
    'Cover',
    'Documents',
    'Audio',
    'Other',
  ];

  static Future<BookAttachmentScanResult> scanBook({
    required Directory rootDirectory,
    required String bookId,
  }) async {
    final bookFolder = Directory(
      '${rootDirectory.path}'
      '${Platform.pathSeparator}$bookId',
    );

    final files = <String, List<String>>{
      for (final category in categories) category: [],
    };

    final warnings = <String>[];

    if (!await bookFolder.exists()) {
      warnings.add('Book attachment folder does not exist.');

      return BookAttachmentScanResult(
        bookId: bookId,
        folderPath: bookFolder.path,
        filesByCategory: files,
        warnings: warnings,
      );
    }

    for (final category in categories) {
      final categoryFolder = Directory(
        '${bookFolder.path}'
        '${Platform.pathSeparator}$category',
      );

      if (!await categoryFolder.exists()) {
        warnings.add('Missing folder: $category');
        continue;
      }

      try {
        await for (final entity in categoryFolder.list(
          recursive: true,
          followLinks: false,
        )) {
          if (entity is File) {
            files[category]!.add(entity.path);
          }
        }
      } catch (e) {
        warnings.add('Cannot read $category: $e');
      }
    }

    return BookAttachmentScanResult(
      bookId: bookId,
      folderPath: bookFolder.path,
      filesByCategory: files,
      warnings: warnings,
    );
  }

  static Future<List<BookAttachmentScanResult>> scanAll({
    required Directory rootDirectory,
    required List<String> bookIds,
  }) async {
    final results = <BookAttachmentScanResult>[];

    for (final bookId in bookIds) {
      final result = await scanBook(
        rootDirectory: rootDirectory,
        bookId: bookId,
      );

      results.add(result);
    }

    return results;
  }
}
