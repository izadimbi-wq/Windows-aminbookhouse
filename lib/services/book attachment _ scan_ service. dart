
import 'dart:io';

import '../models/book_attachment.dart';
import 'book_attachment_name_parser.dart';

/// Reason why a file was not accepted during scanning.
enum AttachmentScanIssueType {
  unmatchedBookId,
  unsupportedExtension,
  duplicateDestination,
  unreadableFile,
}

/// A file that could not be included in the upload preview.
class AttachmentScanIssue {
  const AttachmentScanIssue({
    required this.filePath,
    required this.type,
    required this.message,
  });

  final String filePath;
  final AttachmentScanIssueType type;
  final String message;
}

/// Result of scanning one attachment source directory.
class AttachmentFolderScanResult {
  const AttachmentFolderScanResult({
    required this.type,
    required this.sourceDirectory,
    required this.attachments,
    required this.issues,
  });

  final BookAttachmentType type;
  final String sourceDirectory;
  final List<BookAttachment> attachments;
  final List<AttachmentScanIssue> issues;

  int get acceptedCount => attachments.length;

  int get rejectedCount => issues.length;
}

/// Complete preview result for all attachment folders.
class BookAttachmentScanResult {
  const BookAttachmentScanResult({
    required this.folders,
  });

  final List<AttachmentFolderScanResult> folders;

  List<BookAttachment> get attachments => [
        for (final folder in folders) ...folder.attachments,
      ];

  List<AttachmentScanIssue> get issues => [
        for (final folder in folders) ...folder.issues,
      ];

  int get acceptedCount =>
      folders.fold(0, (sum, folder) => sum + folder.acceptedCount);

  int get rejectedCount =>
      folders.fold(0, (sum, folder) => sum + folder.rejectedCount);

  int get totalCount => acceptedCount + rejectedCount;

  int get totalSizeBytes => attachments.fold(
        0,
        (sum, attachment) => sum + attachment.fileSize,
      );

  Map<String, int> get countsByType => {
        for (final type in BookAttachmentType.values)
          type.key: folders
              .where((folder) => folder.type == type)
              .fold(0, (sum, folder) => sum + folder.acceptedCount),
      };
}

/// Scans COVER, TEXT and AUDIOBOOK source folders.
///
/// This service is read-only:
/// - Does not rename files.
/// - Does not move or copy files.
/// - Does not delete files.
/// - Does not modify the database.
/// - Does not upload anything to GitHub.
///
/// BookID matching is delegated to BookAttachmentNameParser.
class BookAttachmentScanService {
  /// Scans all three attachment folders independently.
  ///
  /// The [bookIds] collection must contain the real BookIDs
  /// from the current catalog.
  ///
  /// Folder paths are supplied by the caller.
  Future<BookAttachmentScanResult> scanAll({
    required String coverDirectory,
    required String textDirectory,
    required String audiobookDirectory,
    required Iterable<String> bookIds,
  }) async {
    final knownBookIds = bookIds
        .map((id) => id.trim().toUpperCase())
        .where((id) => id.isNotEmpty)
        .toSet();

    final results = <AttachmentFolderScanResult>[];

    final destinations = <String>{};

    final sources = <BookAttachmentType, String>{
      BookAttachmentType.cover: coverDirectory,
      BookAttachmentType.text: textDirectory,
      BookAttachmentType.audiobook: audiobookDirectory,
    };

    for (final entry in sources.entries) {
      final result = await scanFolder(
        directoryPath: entry.value,
        type: entry.key,
        bookIds: knownBookIds,
        usedDestinations: destinations,
      );

      results.add(result);
    }

    // Keep audio chapters in numeric order.
    for (final result in results) {
      if (result.type == BookAttachmentType.audiobook) {
        result.attachments.sort(_compareAudioChapters);
      }
    }

    return BookAttachmentScanResult(
      folders: List.unmodifiable(results),
    );
  }

  /// Scans one attachment folder.
  ///
  /// Subdirectories are also scanned, but original filenames
  /// and source paths are preserved.
  Future<AttachmentFolderScanResult> scanFolder({
    required String directoryPath,
    required BookAttachmentType type,
    required Iterable<String> bookIds,
    Set<String>? usedDestinations,
  }) async {
    final accepted = <BookAttachment>[];
    final issues = <AttachmentScanIssue>[];

    final directory = Directory(directoryPath);

    if (!await directory.exists()) {
      issues.add(
        AttachmentScanIssue(
          filePath: directoryPath,
          type: AttachmentScanIssueType.unreadableFile,
          message: 'Attachment source directory does not exist.',
        ),
      );

      return AttachmentFolderScanResult(
        type: type,
        sourceDirectory: directoryPath,
        attachments: accepted,
        issues: issues,
      );
    }

    final destinations = usedDestinations ?? <String>{};

    try {
      await for (final entity in directory.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is! File) continue;

        try {
          final fileName = entity.uri.pathSegments.isNotEmpty
              ? Uri.decodeComponent(entity.uri.pathSegments.last)
              : '';

          final match = BookAttachmentNameParser.parse(
            fileName: fileName,
            bookIds: bookIds,
            type: type,
          );

          if (match == null) {
            final extension = _extensionOf(fileName);

            final allowed = _isAllowedExtension(
              extension,
              type,
            );

            issues.add(
              AttachmentScanIssue(
                filePath: entity.path,
                type: allowed
                    ? AttachmentScanIssueType.unmatchedBookId
                    : AttachmentScanIssueType.unsupportedExtension,
                message: allowed
                    ? 'No matching catalog BookID was found.'
                    : 'File extension is not supported for ${type.key}.',
              ),
            );

            continue;
          }

          final size = await entity.length();

          // The repository destination uses the original filename.
          // Duplicate destination paths must never be silently overwritten.
          final destination =
              'assets/Attachments/${type.key}/$fileName';

          final destinationKey = destination.toLowerCase();

          if (!destinations.add(destinationKey)) {
            issues.add(
              AttachmentScanIssue(
                filePath: entity.path,
                type: AttachmentScanIssueType.duplicateDestination,
                message: 'Another file has the same repository destination.',
              ),
            );

            continue;
          }

          accepted.add(
            BookAttachment(
              attachmentId:
                  '${type.key}:${match.bookId}:$fileName:${entity.path}',
              bookId: match.bookId,
              type: type,
              fileName: fileName,
              sourcePath: entity.path,
              repositoryPath: destination,
              extension: match.extension,
              fileSize: size,
              chapterNumber: match.chapterNumber,
              chapterLabel: match.chapterLabel,
            ),
          );
        } on FileSystemException catch (error) {
          issues.add(
            AttachmentScanIssue(
              filePath: entity.path,
              type: AttachmentScanIssueType.unreadableFile,
              message: error.message,
            ),
          );
        } on FormatException catch (error) {
          issues.add(
            AttachmentScanIssue(
              filePath: entity.path,
              type: AttachmentScanIssueType.unreadableFile,
              message: error.message,
            ),
          );
        }
      }
    } on FileSystemException catch (error) {
      issues.add(
        AttachmentScanIssue(
          filePath: directoryPath,
          type: AttachmentScanIssueType.unreadableFile,
          message: error.message,
        ),
      );
    }

    return AttachmentFolderScanResult(
      type: type,
      sourceDirectory: directoryPath,
      attachments: List.unmodifiable(accepted),
      issues: List.unmodifiable(issues),
    );
  }

  static String _extensionOf(String fileName) {
    final index = fileName.lastIndexOf('.');
    if (index <= 0 || index == fileName.length - 1) {
      return '';
    }
    return fileName.substring(index + 1).toLowerCase();
  }

  static bool _isAllowedExtension(
    String extension,
    BookAttachmentType type,
  ) {
    switch (type) {
      case BookAttachmentType.cover:
        return BookAttachmentNameParser.coverExtensions
            .contains(extension);
      case BookAttachmentType.text:
        return BookAttachmentNameParser.textExtensions
            .contains(extension);
      case BookAttachmentType.audiobook:
        return BookAttachmentNameParser.audioExtensions
            .contains(extension);
    }
  }

  static int _compareAudioChapters(
    BookAttachment a,
    BookAttachment b,
  ) {
    final idComparison =
        a.normalizedBookId.compareTo(b.normalizedBookId);

    if (idComparison != 0) return idComparison;

    final chapterA = a.chapterNumber;
    final chapterB = b.chapterNumber;

    if (chapterA != null && chapterB != null) {
      final comparison = chapterA.compareTo(chapterB);
      if (comparison != 0) return comparison;
    } else if (chapterA != null) {
      return -1;
    } else if (chapterB != null) {
      return 1;
    }

    return a.fileName.toLowerCase().compareTo(
          b.fileName.toLowerCase(),
        );
  }
}

