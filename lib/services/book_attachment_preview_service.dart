

import '../models/book_attachment.dart';
import 'book_attachment_scan_service.dart';
import 'book_attachment_integrity_service.dart';

enum AttachmentPreviewStatus {
  ready,
  warning,
  blocked,
}

class BookAttachmentPreview {
  const BookAttachmentPreview({
    required this.bookId,
    required this.covers,
    required this.texts,
    required this.audiobooks,
    required this.duplicateFiles,
    required this.issues,
    required this.status,
  });

  final String bookId;

  final List<BookAttachment> covers;
  final List<BookAttachment> texts;
  final List<BookAttachment> audiobooks;

  /// Files with identical SHA-256 content.
  final List<BookAttachment> duplicateFiles;

  final List<AttachmentIntegrityIssue> issues;

  final AttachmentPreviewStatus status;

  List<BookAttachment> get attachments => [
        ...covers,
        ...texts,
        ...audiobooks,
      ];

  int get totalFiles => attachments.length;

  int get totalSizeBytes => attachments.fold(
        0,
        (sum, item) => sum + item.fileSize,
      );

  bool get hasDuplicates => duplicateFiles.isNotEmpty;

  bool get hasIssues => issues.isNotEmpty;

  int get coverCount => covers.length;

  int get textCount => texts.length;

  int get audiobookCount => audiobooks.length;
}

class BookAttachmentPreviewResult {
  const BookAttachmentPreviewResult({
    required this.books,
    required this.globalIssues,
    required this.duplicateGroups,
    required this.totalScanned,
    required this.totalVerified,
    required this.totalRejected,
  });

  final List<BookAttachmentPreview> books;

  /// Issues which cannot safely be assigned to a particular BookID.
  final List<AttachmentScanIssue> globalIssues;

  final List<AttachmentDuplicateGroup> duplicateGroups;

  final int totalScanned;
  final int totalVerified;
  final int totalRejected;

  int get totalBooks => books.length;

  int get readyBooks => books
      .where((book) => book.status == AttachmentPreviewStatus.ready)
      .length;

  int get warningBooks => books
      .where((book) => book.status == AttachmentPreviewStatus.warning)
      .length;

  int get blockedBooks => books
      .where((book) => book.status == AttachmentPreviewStatus.blocked)
      .length;

  int get totalFiles => books.fold(
        0,
        (sum, book) => sum + book.totalFiles,
      );

  int get totalSizeBytes => books.fold(
        0,
        (sum, book) => sum + book.totalSizeBytes,
      );

  bool get hasGlobalIssues => globalIssues.isNotEmpty;

  bool get hasDuplicates => duplicateGroups.isNotEmpty;
}

/// Builds a read-only upload preview.
///
/// This service does not:
/// - Upload files.
/// - Delete files.
/// - Rename files.
/// - Move or copy files.
/// - Change the catalog database.
/// - Modify GitHub repositories.
class BookAttachmentPreviewService {
  BookAttachmentPreviewResult buildPreview({
    required BookAttachmentScanResult scanResult,
    required AttachmentIntegrityResult integrityResult,
    required Iterable<String> catalogBookIds,
  }) {
    final knownIds = catalogBookIds
        .map((id) => id.trim().toUpperCase())
        .where((id) => id.isNotEmpty)
        .toSet();

    final verifiedByPath = <String, BookAttachment>{
      for (final attachment in integrityResult.attachments)
        _pathKey(attachment.sourcePath): attachment,
    };

    final scanIssuesByPath = <String, List<AttachmentScanIssue>>{};

    for (final issue in scanResult.issues) {
      scanIssuesByPath
          .putIfAbsent(_pathKey(issue.filePath), () => [])
          .add(issue);
    }

    final integrityIssuesByPath =
        <String, List<AttachmentIntegrityIssue>>{};

    for (final issue in integrityResult.issues) {
      integrityIssuesByPath
          .putIfAbsent(_pathKey(issue.filePath), () => [])
          .add(issue);
    }

    final groups = <String, List<BookAttachment>>{};

    final bookIssues =
        <String, List<AttachmentIntegrityIssue>>{};

    final globalIssues = <AttachmentScanIssue>[];

    final duplicatePaths = <String>{};

    for (final duplicateGroup in integrityResult.duplicateGroups) {
      for (final attachment in duplicateGroup.attachments) {
        duplicatePaths.add(_pathKey(attachment.sourcePath));
      }
    }

    for (final attachment in integrityResult.attachments) {
      final bookId = attachment.normalizedBookId;

      if (!knownIds.contains(bookId)) {
        globalIssues.add(
          AttachmentScanIssue(
            filePath: attachment.sourcePath,
            type: AttachmentScanIssueType.unmatchedBookId,
            message: 'BookID is not present in the current catalog.',
          ),
        );

        continue;
      }

      groups.putIfAbsent(bookId, () => []).add(attachment);
    }

    // Convert scanning and integrity errors into book-level warnings.
    for (final entry in scanIssuesByPath.entries) {
      for (final issue in entry.value) {
        final attachment = _findScannedAttachment(
          scanResult,
          entry.key,
        );

        if (attachment == null ||
            !knownIds.contains(attachment.normalizedBookId)) {
          globalIssues.add(issue);
          continue;
        }

        bookIssues
            .putIfAbsent(
              attachment.normalizedBookId,
              () => [],
            )
            .add(
              AttachmentIntegrityIssue(
                filePath: issue.filePath,
                type: AttachmentIntegrityIssueType.unreadableFile,
                message: issue.message,
              ),
            );
      }
    }

    for (final entry in integrityIssuesByPath.entries) {
      final attachment = _findScannedAttachment(
        scanResult,
        entry.key,
      );

      if (attachment == null) {
        for (final issue in entry.value) {
          globalIssues.add(
            AttachmentScanIssue(
              filePath: issue.filePath,
              type: AttachmentScanIssueType.unreadableFile,
              message: issue.message,
            ),
          );
        }
        continue;
      }

      bookIssues
          .putIfAbsent(
            attachment.normalizedBookId,
            () => [],
          )
          .addAll(entry.value);
    }

    final previews = <BookAttachmentPreview>[];

    final sortedBookIds = groups.keys.toList()..sort();

    for (final bookId in sortedBookIds) {
      final attachments = groups[bookId]!;

      final covers = <BookAttachment>[];
      final texts = <BookAttachment>[];
      final audiobooks = <BookAttachment>[];
      final duplicateFiles = <BookAttachment>[];

      for (final attachment in attachments) {
        switch (attachment.type) {
          case BookAttachmentType.cover:
            covers.add(attachment);
            break;

          case BookAttachmentType.text:
            texts.add(attachment);
            break;

          case BookAttachmentType.audiobook:
            audiobooks.add(attachment);
            break;
        }

        if (duplicatePaths.contains(
          _pathKey(attachment.sourcePath),
        )) {
          duplicateFiles.add(attachment);
        }
      }

      // Sort audiobook chapters numerically.
      audiobooks.sort(_compareAudioChapters);

      covers.sort(_compareFileNames);
      texts.sort(_compareFileNames);

      final issues = bookIssues[bookId] ?? [];

      final hasDuplicate = duplicateFiles.isNotEmpty;

      final status = issues.isNotEmpty
          ? AttachmentPreviewStatus.blocked
          : hasDuplicate
              ? AttachmentPreviewStatus.warning
              : AttachmentPreviewStatus.ready;

      previews.add(
        BookAttachmentPreview(
          bookId: bookId,
          covers: List.unmodifiable(covers),
          texts: List.unmodifiable(texts),
          audiobooks: List.unmodifiable(audiobooks),
          duplicateFiles: List.unmodifiable(duplicateFiles),
          issues: List.unmodifiable(issues),
          status: status,
        ),
      );
    }

    return BookAttachmentPreviewResult(
      books: List.unmodifiable(previews),
      globalIssues: List.unmodifiable(globalIssues),
      duplicateGroups: integrityResult.duplicateGroups,
      totalScanned: scanResult.acceptedCount,
      totalVerified: integrityResult.verifiedCount,
      totalRejected: scanResult.rejectedCount +
          integrityResult.failedCount,
    );
  }

  BookAttachment? _findScannedAttachment(
    BookAttachmentScanResult result,
    String pathKey,
  ) {
    for (final attachment in result.attachments) {
      if (_pathKey(attachment.sourcePath) == pathKey) {
        return attachment;
      }
    }

    return null;
  }

  String _pathKey(String path) {
    return path.replaceAll('\\', '/').toLowerCase();
  }

  int _compareFileNames(
    BookAttachment a,
    BookAttachment b,
  ) {
    return a.fileName.toLowerCase().compareTo(
          b.fileName.toLowerCase(),
        );
  }

  int _compareAudioChapters(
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

    return _compareFileNames(a, b);
  }
}
