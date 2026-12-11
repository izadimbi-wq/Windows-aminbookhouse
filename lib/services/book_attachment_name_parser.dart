
import '../models/book_attachment.dart';

/// Result of matching a filename to a catalog BookID.
class BookAttachmentNameMatch {
  const BookAttachmentNameMatch({
    required this.bookId,
    required this.type,
    required this.fileName,
    required this.extension,
    required this.suffix,
    this.chapterNumber,
    this.chapterLabel,
  });

  final String bookId;
  final BookAttachmentType type;
  final String fileName;
  final String extension;

  /// Characters appearing after BookID and before the extension.
  final String suffix;

  final int? chapterNumber;
  final String? chapterLabel;

  bool get isAudiobook =>
      type == BookAttachmentType.audiobook;
}

/// Matches attachment filenames against existing catalog BookIDs.
///
/// This class only examines names. It never reads, moves, renames,
/// deletes or uploads files.
class BookAttachmentNameParser {
  static const Set<String> coverExtensions = {
    'jpg', 'jpeg', 'png', 'webp', 'gif',
  };

  static const Set<String> textExtensions = {
    'pdf', 'epub', 'djvu', 'djv',
    'doc', 'docx', 'txt', 'rtf', 'mobi',
  };

  static const Set<String> audioExtensions = {
    'mp3', 'm4a', 'aac', 'wav',
    'ogg', 'opus', 'flac', 'wma',
  };

  static final RegExp _validBookId = RegExp(
    r'^[A-Z0-9]+(?:-[A-Z0-9]+)*$',
  );

  static final RegExp _validSuffix = RegExp(
    r'^[A-Z0-9][A-Z0-9 _.-]*$',
  );

  static final RegExp _chapterPattern = RegExp(
    r'(?:^|[\s._-])chap(?:ter)?[\s._-]?(\d+)',
    caseSensitive: false,
  );

  /// Returns a match when the filename belongs to one known BookID.
  ///
  /// [type] is determined by the source folder, not by the filename.
  /// Unknown extensions and unmatched filenames return null.
  static BookAttachmentNameMatch? parse({
    required String fileName,
    required Iterable<String> bookIds,
    required BookAttachmentType type,
  }) {
    final normalizedName = _baseName(fileName);

    if (normalizedName.isEmpty) return null;

    final dot = normalizedName.lastIndexOf('.');
    if (dot <= 0 || dot == normalizedName.length - 1) {
      return null;
    }

    final stem = normalizedName.substring(0, dot);
    final extension =
        normalizedName.substring(dot + 1).toLowerCase();

    if (!_isAllowedExtension(extension, type)) {
      return null;
    }

    // Normalize and validate catalog IDs.
    final ids = bookIds
        .map((id) => id.trim().toUpperCase())
        .where((id) => _validBookId.hasMatch(id))
        .toSet()
        .toList()
      ..sort((a, b) => b.length.compareTo(a.length));

    final upperStem = stem.toUpperCase();

    for (final id in ids) {
      if (!upperStem.startsWith(id)) continue;

      final suffix = upperStem.substring(id.length);

      // Exact BookID or BookID followed by an alphanumeric suffix.
      if (suffix.isNotEmpty &&
          !_validSuffix.hasMatch(suffix)) {
        continue;
      }

      int? chapterNumber;
      String? chapterLabel;

      if (type == BookAttachmentType.audiobook) {
        final chapter = _chapterPattern.firstMatch(suffix);

        if (chapter != null) {
          chapterNumber = int.tryParse(chapter.group(1)!);
          chapterLabel = chapter.group(0)?.trim();

          if (chapterNumber == null || chapterNumber <= 0) {
            return null;
          }
        }
      }

      return BookAttachmentNameMatch(
        bookId: id,
        type: type,
        fileName: normalizedName,
        extension: extension,
        suffix: stem.substring(id.length),
        chapterNumber: chapterNumber,
        chapterLabel: chapterLabel,
      );
    }

    return null;
  }

  static bool _isAllowedExtension(
    String extension,
    BookAttachmentType type,
  ) {
    switch (type) {
      case BookAttachmentType.cover:
        return coverExtensions.contains(extension);
      case BookAttachmentType.text:
        return textExtensions.contains(extension);
      case BookAttachmentType.audiobook:
        return audioExtensions.contains(extension);
    }
  }

  static String _baseName(String path) {
    final normalized = path.replaceAll('\\', '/');
    return normalized.split('/').last.trim();
  }
}
