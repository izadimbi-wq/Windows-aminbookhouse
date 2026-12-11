

import 'dart:io';

import 'package:crypto/crypto.dart';

import '../models/book_attachment.dart';

enum AttachmentIntegrityIssueType {
  missingFile,
  unreadableFile,
  fileSizeChanged,
  fileChangedDuringHashing,
}

class AttachmentIntegrityIssue {
  const AttachmentIntegrityIssue({
    required this.filePath,
    required this.type,
    required this.message,
  });

  final String filePath;
  final AttachmentIntegrityIssueType type;
  final String message;
}

class AttachmentDuplicateGroup {
  const AttachmentDuplicateGroup({
    required this.sha256,
    required this.attachments,
  });

  final String sha256;
  final List<BookAttachment> attachments;

  int get count => attachments.length;

  int get totalSizeBytes =>
      attachments.fold(0, (sum, item) => sum + item.fileSize);
}

class AttachmentIntegrityResult {
  const AttachmentIntegrityResult({
    required this.attachments,
    required this.issues,
    required this.duplicateGroups,
  });

  /// Attachments with calculated SHA-256 checksums.
  final List<BookAttachment> attachments;

  /// Files that could not pass integrity verification.
  final List<AttachmentIntegrityIssue> issues;

  /// Groups of different files with identical content.
  final List<AttachmentDuplicateGroup> duplicateGroups;

  int get verifiedCount => attachments.length;

  int get failedCount => issues.length;

  int get duplicateFileCount => duplicateGroups.fold(
        0,
        (sum, group) => sum + group.count,
      );

  int get duplicateGroupCount => duplicateGroups.length;

  bool get hasErrors => issues.isNotEmpty;

  bool get hasDuplicates => duplicateGroups.isNotEmpty;
}

/// Calculates SHA-256 and verifies attachment integrity.
///
/// This service is read-only:
/// - Does not modify original files.
/// - Does not rename or move files.
/// - Does not delete duplicate files.
/// - Does not modify the database.
/// - Does not upload anything.
class BookAttachmentIntegrityService {
  /// Calculates SHA-256 for all scanned attachments.
  ///
  /// The original file size recorded during scanning is checked
  /// before hashing. File metadata is checked again afterwards.
  Future<AttachmentIntegrityResult> verifyAll({
    required Iterable<BookAttachment> attachments,
  }) async {
    final verified = <BookAttachment>[];
    final issues = <AttachmentIntegrityIssue>[];

    for (final attachment in attachments) {
      final result = await verifyOne(attachment);

      if (result.attachment != null) {
        verified.add(result.attachment!);
      }

      if (result.issue != null) {
        issues.add(result.issue!);
      }
    }

    final hashGroups = <String, List<BookAttachment>>{};

    for (final attachment in verified) {
      final hash = attachment.sha256!;

      hashGroups.putIfAbsent(hash, () => []).add(attachment);
    }

    final duplicateGroups = hashGroups.entries
        .where((entry) => entry.value.length > 1)
        .map(
          (entry) => AttachmentDuplicateGroup(
            sha256: entry.key,
            attachments: List.unmodifiable(entry.value),
          ),
        )
        .toList();

    return AttachmentIntegrityResult(
      attachments: List.unmodifiable(verified),
      issues: List.unmodifiable(issues),
      duplicateGroups: List.unmodifiable(duplicateGroups),
    );
  }

  /// Verifies one file and returns its SHA-256 checksum.
  Future<_SingleIntegrityResult> verifyOne(
    BookAttachment attachment,
  ) async {
    final file = File(attachment.sourcePath);

    try {
      if (!await file.exists()) {
        return _SingleIntegrityResult(
          issue: AttachmentIntegrityIssue(
            filePath: attachment.sourcePath,
            type: AttachmentIntegrityIssueType.missingFile,
            message: 'Source file no longer exists.',
          ),
        );
      }

      final before = await file.stat();

      if (before.type != FileSystemEntityType.file) {
        return _SingleIntegrityResult(
          issue: AttachmentIntegrityIssue(
            filePath: attachment.sourcePath,
            type: AttachmentIntegrityIssueType.unreadableFile,
            message: 'Source path is not a regular file.',
          ),
        );
      }

      // Ensure the file has not changed size since scanning.
      if (before.size != attachment.fileSize) {
        return _SingleIntegrityResult(
          issue: AttachmentIntegrityIssue(
            filePath: attachment.sourcePath,
            type: AttachmentIntegrityIssueType.fileSizeChanged,
            message:
                'File size changed after the initial directory scan.',
          ),
        );
      }

      // Stream the file instead of loading the entire file into memory.
      final digest = await sha256.bind(file.openRead()).first;

      final after = await file.stat();

      // Check metadata again to detect changes during hashing.
      if (before.size != after.size ||
          before.modified != after.modified) {
        return _SingleIntegrityResult(
          issue: AttachmentIntegrityIssue(
            filePath: attachment.sourcePath,
            type:
                AttachmentIntegrityIssueType.fileChangedDuringHashing,
            message:
                'File changed while its checksum was being calculated.',
          ),
        );
      }

      final updatedAttachment = attachment.copyWith(
        sha256: digest.toString(),
      );

      return _SingleIntegrityResult(
        attachment: updatedAttachment,
      );
    } on FileSystemException catch (error) {
      return _SingleIntegrityResult(
        issue: AttachmentIntegrityIssue(
          filePath: attachment.sourcePath,
          type: AttachmentIntegrityIssueType.unreadableFile,
          message: error.message,
        ),
      );
    } on IOException catch (error) {
      return _SingleIntegrityResult(
        issue: AttachmentIntegrityIssue(
          filePath: attachment.sourcePath,
          type: AttachmentIntegrityIssueType.unreadableFile,
          message: error.toString(),
        ),
      );
    }
  }
}

class _SingleIntegrityResult {
  const _SingleIntegrityResult({
    this.attachment,
    this.issue,
  });

  final BookAttachment? attachment;
  final AttachmentIntegrityIssue? issue;
}
