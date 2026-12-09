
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

  int get totalFiles => filesByCategory.values.fold(
        0,
        (total, files) => total + files.length,
      );

  int get totalCategories => filesByCategory.values
      .where((files) => files.isNotEmpty)
      .length;
}

class BookAttachmentScanner {
  BookAttachmentScanner._();

  static const List<String> categories = [
    'Cover',
    'Documents',
    'Audio',
    'Other',
  ];

  static String _categoryFor(FileSystemEntity entity) {
    final parent = entity.parent.path
        .split(Platform.pathSeparator)
        .where((part) => part.isNotEmpty)
        .toList();

    if (parent.isEmpty) return 'Other';

    final name = parent.last.toLowerCase();

    switch (name) {
      case 'cover':
      case 'covers':
      case 'جلد':
        return 'Cover';

      case 'documents':
      case 'document':
      case 'pdf':
      case 'ebooks':
      case 'متن':
        return 'Documents';

      case 'audio':
      case 'audiobook':
      case 'audiobooks':
      case 'صوت':
        return 'Audio';

      default:
        return 'Other';
    }
  }

  static Future<BookAttachmentScanResult> scanBook({
    required Directory rootDirectory,
    required String bookId,
  }) async {
    final bookFolder = Directory(
      '${rootDirectory.path}'
      '${Platform.pathSeparator}$bookId',
    );

    final files = <String, List<String>>{
      for (final category in categories) category: <String>[],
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

    try {
      await for (final entity in bookFolder.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is! File) continue;

        final category = _categoryFor(entity);
        files.putIfAbsent(category, () => <String>[]);
        files[category]!.add(entity.path);
      }
    } catch (e) {
      warnings.add('Cannot scan attachment folder: $e');
    }

    for (final list in files.values) {
      list.sort();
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
      results.add(
        await scanBook(
          rootDirectory: rootDirectory,
          bookId: bookId,
        ),
      );
    }

    return results;
  }
}
