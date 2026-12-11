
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

  int get readyBooks =>
      books.where((book) => book.canUpload).length;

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

  /// Only books with at least one verified attachment can proceed.
  bool get canProceedToNextStage =>
      books.isNotEmpty &&
      globalIssues.isEmpty &&
      books.every((book) => book.canUpload);
}

/// Builds a read-only preview.
class BookAttachmentPreviewService {
  BookAttachmentPreviewResult buildPreview({
    required BookAttachmentScanResult scanResult,
    required AttachmentIntegrityResult integrityResult,
    required Iterable<String> catalogBookIds,
    Iterable<String> selectedBookIds = const [],
  }) {
    final knownIds = catalogBookIds
        .map((id) => id.trim().toUpperCase())
        .where((id) => id.isNotEmpty)
        .toSet();

    final requestedIds = selectedBookIds
        .map((id) => id.trim().toUpperCase())
        .where((id) => id.isNotEmpty && knownIds.contains(id))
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
    final bookIssues = <String, List<AttachmentIntegrityIssue>>{};
    final globalIssues = <AttachmentScanIssue>[];
    final integrityIssuePaths = <String>{};

    // 1. Integrity errors.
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
          .putIfAbsent(scanned.normalizedBookId, () => [])
          .add(issue);
    }

    // 2. Scan errors.
    for (final issue in scanResult.issues) {
      final bookId = _findBookIdFromFilename(
        issue.filePath,
        knownIds,
      );

      if (bookId == null) {
        globalIssues.add(issue);
        continue;
      }

      bookIssues.putIfAbsent(bookId, () => []).add(
            AttachmentIntegrityIssue(
              filePath: issue.filePath,
              type: AttachmentIntegrityIssueType.unreadableFile,
              message: issue.message,
            ),
          );
    }

    // 3. Accept only scanned and verified files.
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
        if (!integrityIssuePaths.contains(entry.key)) {
          bookIssues.putIfAbsent(bookId, () => []).add(
                AttachmentIntegrityIssue(
                  filePath: scanned.sourcePath,
                  type: AttachmentIntegrityIssueType.unreadableFile,
                  message: 'File has not passed integrity verification.',
                ),
              );
        }
        continue;
      }

      groups.putIfAbsent(bookId, () => []).add(verified);
    }

    // 4. Identify duplicate content.
    final duplicatePaths = <String>{};

    for (final group in integrityResult.duplicateGroups) {
      for (final attachment in group.attachments) {
        duplicatePaths.add(_pathKey(attachment.sourcePath));
      }
    }

    // 5. Include every selected BookID, even with no attachments.
    final allBookIds = <String>{
      ...requestedIds,
      ...groups.keys,
      ...bookIssues.keys,
    }.toList()
      ..sort();

    final previews = <BookAttachmentPreview>[];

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

        if (duplicatePaths.contains(_pathKey(attachment.sourcePath))) {
          duplicateFiles.add(attachment);
        }
      }

      covers.sort(_compareFileNames);
      texts.sort(_compareFileNames);
      audiobooks.sort(_compareAudioChapters);

      final issues = List<AttachmentIntegrityIssue>.unmodifiable(
        bookIssues[bookId] ?? [],
      );

      final status = issues.isNotEmpty
          ? AttachmentPreviewStatus.blocked
          : duplicateFiles.isNotEmpty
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
