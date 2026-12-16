import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aminbookhouse/models/book_attachment.dart';
import 'package:aminbookhouse/services/github_attachment_upload_service.dart';

BookAttachment attachment({
  BookAttachmentType type = BookAttachmentType.text,
  String path = 'assets/Attachments/TEXT/UR0001.pdf',
  String fileName = 'UR0001.pdf',
}) {
  return BookAttachment(
    attachmentId: 'test-1',
    bookId: 'UR0001',
    type: type,
    fileName: fileName,
    sourcePath: r'C:\\temp\\UR0001.pdf',
    repositoryPath: path,
    extension: 'pdf',
    fileSize: 10,
  );
}

// Focused regression tests for the GitHub attachment upload path.
void main() {
  group('attachmentBytesMatchVerifiedChecksum', () {
    test('accepts unchanged verified bytes', () {
      final bytes = utf8.encode('verified attachment');
      final verified = attachment().copyWith(
        sha256: sha256.convert(bytes).toString(),
      );
      expect(
        attachmentBytesMatchVerifiedChecksum(verified, bytes),
        isTrue,
      );
    });

    test('rejects changed bytes and missing checksums', () {
      final bytes = utf8.encode('original content');
      final verified = attachment().copyWith(
        sha256: sha256.convert(bytes).toString(),
      );
      expect(
        attachmentBytesMatchVerifiedChecksum(
          verified,
          utf8.encode('modified content'),
        ),
        isFalse,
      );
      expect(
        attachmentBytesMatchVerifiedChecksum(attachment(), bytes),
        isFalse,
      );
    });
  });

  group('validateAttachmentRepositoryPath', () {
    test('accepts a direct file in TEXT', () {
      expect(
        validateAttachmentRepositoryPath(attachment()),
        'assets/Attachments/TEXT/UR0001.pdf',
      );
    });

    test('normalizes Windows separators', () {
      expect(
        validateAttachmentRepositoryPath(
          attachment(path: r'assets\Attachments\TEXT\UR0001.pdf'),
        ),
        'assets/Attachments/TEXT/UR0001.pdf',
      );
    });

    test('preserves attachment filenames containing spaces', () {
      expect(
        validateAttachmentRepositoryPath(
          attachment(
            type: BookAttachmentType.audiobook,
            path: 'assets/Attachments/AUDIOBOOK/UR0001 chapter1.mp3',
            fileName: 'UR0001 chapter1.mp3',
          ),
        ),
        'assets/Attachments/AUDIOBOOK/UR0001 chapter1.mp3',
      );
    });

    test('accepts COVER and AUDIOBOOK destinations', () {
      expect(
        validateAttachmentRepositoryPath(
          attachment(
            type: BookAttachmentType.cover,
            path: 'assets/Attachments/COVER/UR0001.jpg',
            fileName: 'UR0001.jpg',
          ),
        ),
        'assets/Attachments/COVER/UR0001.jpg',
      );
      expect(
        validateAttachmentRepositoryPath(
          attachment(
            type: BookAttachmentType.audiobook,
            path: 'assets/Attachments/AUDIOBOOK/UR0001-ch1.mp3',
            fileName: 'UR0001-ch1.mp3',
          ),
        ),
        'assets/Attachments/AUDIOBOOK/UR0001-ch1.mp3',
      );
    });

    test('rejects empty and dot-segment destinations', () {
      expect(
        () => validateAttachmentRepositoryPath(
          attachment(path: 'assets/Attachments/TEXT/'),
        ),
        throwsA(isA<AttachmentUploadException>()),
      );
      expect(
        () => validateAttachmentRepositoryPath(
          attachment(path: 'assets/Attachments/TEXT/.'),
        ),
        throwsA(isA<AttachmentUploadException>()),
      );
    });

    test('rejects nested folders and path traversal', () {
      expect(
        () => validateAttachmentRepositoryPath(
          attachment(path: 'assets/Attachments/TEXT/sub/UR0001.pdf'),
        ),
        throwsA(isA<AttachmentUploadException>()),
      );
      expect(
        () => validateAttachmentRepositoryPath(
          attachment(path: 'assets/Attachments/TEXT/../UR0001.pdf'),
        ),
        throwsA(isA<AttachmentUploadException>()),
      );
    });

    test('rejects filenames containing path separators', () {
      expect(
        () => validateAttachmentRepositoryPath(
          attachment(
            path: 'assets/Attachments/TEXT/bad\\name.pdf',
            fileName: 'bad\\name.pdf',
          ),
        ),
        throwsA(isA<AttachmentUploadException>()),
      );
    });

    test('rejects type-folder mismatch and filename mismatch', () {
      expect(
        () => validateAttachmentRepositoryPath(
          attachment(path: 'assets/Attachments/COVER/UR0001.pdf'),
        ),
        throwsA(isA<AttachmentUploadException>()),
      );
      expect(
        () => validateAttachmentRepositoryPath(
          attachment(path: 'assets/Attachments/TEXT/OTHER.pdf'),
        ),
        throwsA(isA<AttachmentUploadException>()),
      );
    });
  });
}
