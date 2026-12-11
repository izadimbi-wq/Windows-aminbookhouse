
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

  int get coverCount => covers.length;
  int get textCount => texts.length;
  int get audiobookCount => audiobooks.length;

  bool get hasDuplicates => duplicateFiles.isNotEmpty;
  bool get hasIssues => issues.isNotEmpty;

  /// Only completely verified files can be considered ready.
  bool get canUpload =>
      status == AttachmentPreviewStatus.ready &&
      attachments.isNotEmpty &&
      issues.isEmpty &&
      duplicateFiles.isEmpty;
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
  final List<AttachmentScanIssue> globalIssues;
  final List<AttachmentDuplicateGroup> duplicateGroups;

  final int totalScanned;
  final int totalVerified;
  final int totalRejected;

  int get totalBooks => books.length;

  int get readyBooks => books
      .where((book) => book.canUpload)
      .length;

  int get warningBooks => books
      .where((book) =>
          book.status == AttachmentPreviewStatus.warning)
      .length;

  int get blockedBooks => books
      .where((book) =>
          book.status == AttachmentPreviewStatus.blocked)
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

  /// Upload is not performed by this service.
  /// This property only reports whether the preview is clean.
  bool get canProceedToNextStage =>
      globalIssues.isEmpty &&
      books.every((book) => book.canUpload);
}

/// Builds a read-only preview from scanning and integrity results.
///
/// No file is uploaded, deleted, moved, renamed or modified.
/// No database or GitHub operation is performed.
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

    final scannedByPath = <String, BookAttachment>{
      for (final item in scanResult.attachments)
        _pathKey(item.sourcePath): item,
    };

    final verifiedByPath = <String, BookAttachment>{
      for (final item in integrityResult.attachments)
        _pathKey(item.sourcePath): item,
    };

    final groups = <String, List<BookAttachment>>{};

    final bookIssues =
        <String, List<AttachmentIntegrityIssue>>{};

    final globalIssues = <AttachmentScanIssue>[];

    final scanIssuePaths = <String>{};
    final integrityIssuePaths = <String>{};

    // --------------------------------------------------
    // 1. Group integrity errors by their original paths.
    // --------------------------------------------------

    for (final issue in integrityResult.issues) {
      final key = _pathKey(issue.filePath);
      integrityIssuePaths.add(key);

      final scanned = scannedByPath[key];

      if (scanned == null ||
          !knownIds.contains(scanned.normalizedBookId)) {
        globalIssues.add(
          AttachmentScanIssue(
            filePath: issue.filePath,
            type: AttachmentScanIssueType.unreadableFile,
            message: issue.message,
          ),
        );
        continue;
      }

      bookIssues
          .putIfAbsent(
            scanned.normalizedBookId,
            () => [],
          )
          .add(issue);
    }

    // --------------------------------------------------
    // 2. Group scan errors.
    // --------------------------------------------------

    for (final issue in scanResult.issues) {
      final key = _pathKey(issue.filePath);
      scanIssuePaths.add(key);

      final bookId = _findBookIdFromFilename(
        issue.filePath,
        knownIds,
      );

      if (bookId == null) {
        globalIssues.add(issue);
        continue;
      }

      bookIssues
          .putIfAbsent(bookId, () => [])
          .add(
            AttachmentIntegrityIssue(
              filePath: issue.filePath,
              type: AttachmentIntegrityIssueType.unreadableFile,
              message: issue.message,
            ),
          );
    }

    // --------------------------------------------------
    // 3. Accept only scanned AND integrity-verified files.
    // --------------------------------------------------

    for (final entry in scannedByPath.entries) {
      final scanned = entry.value;
      final verified = verifiedByPath[entry.key];

      final bookId = scanned.normalizedBookId;

      if (!knownIds.contains(bookId)) {
        globalIssues.add(
          AttachmentScanIssue(
            filePath: scanned.sourcePath,
            type: AttachmentScanIssueType.unmatchedBookId,
            message: 'BookID does not exist in the catalog.',
          ),
        );
        continue;
      }

      if (verified == null) {
        // A scanned file without a successful integrity result
        // must never be shown as ready.
        if (!integrityIssuePaths.contains(entry.key)) {
          bookIssues
              .putIfAbsent(bookId, () => [])
              .add(
                AttachmentIntegrityIssue(
                  filePath: scanned.sourcePath,
                  type: AttachmentIntegrityIssueType.unreadableFile,
                  message:
                      'File has not passed integrity verification.',
                ),
              );
        }
        continue;
      }

      groups.putIfAbsent(bookId, () => []).add(verified);
    }

    // --------------------------------------------------
    // 4. Identify duplicate content using SHA-256.
    // --------------------------------------------------

    final duplicatePaths = <String>{};

    for (final group in integrityResult.duplicateGroups) {
      for (final attachment in group.attachments) {
        duplicatePaths.add(
          _pathKey(attachment.sourcePath),
        );
      }
    }

    // --------------------------------------------------
    // 5. Build one preview per book.
    // --------------------------------------------------

    final previews = <BookAttachmentPreview>[];

    // Include books that have errors but no accepted files.
    final allBookIds = <String>{
      ...groups.keys,
      ...bookIssues.keys,
    }.toList()
      ..sort();

    for (final bookId in allBookIds) {
      final attachments = groups[bookId] ?? [];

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

      covers.sort(_compareFileNames);
      texts.sort(_compareFileNames);
      audiobooks.sort(_compareAudioChapters);

      final issues = List<AttachmentIntegrityIssue>.unmodifiable(
        bookIssues[bookId] ?? [],
      );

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
          issues: issues,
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
      totalRejected:
          scanResult.rejectedCount + integrityResult.failedCount,
    );
  }

  // --------------------------------------------------
  // Helpers
  // --------------------------------------------------

  String _pathKey(String path) {
    return path.replaceAll('\\', '/').toLowerCase();
  }

  String? _findBookIdFromFilename(
    String path,
    Set<String> knownIds,
  ) {
    final normalized = path.replaceAll('\\', '/');
    final fileName = normalized.split('/').last;
    final dot = fileName.lastIndexOf('.');

    if (dot <= 0) return null;

    final stem = fileName.substring(0, dot).toUpperCase();

    final candidates = knownIds.toList()
      ..sort((a, b) => b.length.compareTo(a.length));

    for (final id in candidates) {
      if (!stem.startsWith(id)) continue;

      final suffix = stem.substring(id.length);

      // A suffix must begin with a separator or a letter/digit
      // after the complete BookID boundary.
      if (suffix.isEmpty ||
          RegExp(r'^[\s_.-]').hasMatch(suffix) ||
          RegExp(r'^[A-Z0-9]').hasMatch(suffix)) {
        return id;
      }
    }

    return null;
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
