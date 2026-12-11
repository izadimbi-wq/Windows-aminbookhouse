
enum BookAttachmentType {
  cover,
  text,
  audiobook,
}

extension BookAttachmentTypeExtension on BookAttachmentType {
  String get key {
    switch (this) {
      case BookAttachmentType.cover:
        return 'COVER';
      case BookAttachmentType.text:
        return 'TEXT';
      case BookAttachmentType.audiobook:
        return 'AUDIOBOOK';
    }
  }

  static BookAttachmentType fromKey(String value) {
    switch (value.trim().toUpperCase()) {
      case 'COVER':
        return BookAttachmentType.cover;
      case 'TEXT':
        return BookAttachmentType.text;
      case 'AUDIOBOOK':
        return BookAttachmentType.audiobook;
      default:
        throw FormatException(
          'Unknown attachment type: $value',
        );
    }
  }
}

/// Immutable metadata for a book attachment.
///
/// This model does not read, move, rename, upload or delete files.
/// File operations are handled by dedicated services.
class BookAttachment {
  const BookAttachment({
    required this.attachmentId,
    required this.bookId,
    required this.type,
    required this.fileName,
    required this.sourcePath,
    required this.repositoryPath,
    required this.extension,
    required this.fileSize,
    this.sha256,
    this.gitBlobSha,
    this.chapterNumber,
    this.chapterLabel,
  });

  /// Stable identifier for this attachment.
  final String attachmentId;

  /// Catalog Book ID, for example UR0001.
  final String bookId;

  /// COVER, TEXT or AUDIOBOOK.
  final BookAttachmentType type;

  /// Original filename. Must not be changed.
  final String fileName;

  /// Original local source path.
  final String sourcePath;

  /// Destination path inside the Android repository.
  final String repositoryPath;

  /// File extension without the leading dot.
  final String extension;

  /// File size in bytes.
  final int fileSize;

  /// SHA-256 checksum of the original file, when calculated.
  final String? sha256;

  /// GitHub blob SHA after successful upload.
  final String? gitBlobSha;

  /// Numeric chapter order for audiobook files.
  final int? chapterNumber;

  /// Original chapter label, when available.
  final String? chapterLabel;

  /// Normalized Book ID for matching.
  String get normalizedBookId => bookId.trim().toUpperCase();

  /// Normalized filename extension.
  String get normalizedExtension =>
      extension.trim().replaceFirst('.', '').toLowerCase();

  bool get isAudiobook =>
      type == BookAttachmentType.audiobook;

  bool get hasChapterNumber =>
      isAudiobook && chapterNumber != null;

  bool get isUploaded =>
      gitBlobSha != null && gitBlobSha!.trim().isNotEmpty;

  BookAttachment copyWith({
    String? attachmentId,
    String? bookId,
    BookAttachmentType? type,
    String? fileName,
    String? sourcePath,
    String? repositoryPath,
    String? extension,
    int? fileSize,
    String? sha256,
    String? gitBlobSha,
    int? chapterNumber,
    String? chapterLabel,
  }) {
    return BookAttachment(
      attachmentId: attachmentId ?? this.attachmentId,
      bookId: bookId ?? this.bookId,
      type: type ?? this.type,
      fileName: fileName ?? this.fileName,
      sourcePath: sourcePath ?? this.sourcePath,
      repositoryPath: repositoryPath ?? this.repositoryPath,
      extension: extension ?? this.extension,
      fileSize: fileSize ?? this.fileSize,
      sha256: sha256 ?? this.sha256,
      gitBlobSha: gitBlobSha ?? this.gitBlobSha,
      chapterNumber: chapterNumber ?? this.chapterNumber,
      chapterLabel: chapterLabel ?? this.chapterLabel,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'attachmentId': attachmentId,
      'bookId': normalizedBookId,
      'type': type.key,
      'fileName': fileName,
      'sourcePath': sourcePath,
      'repositoryPath': repositoryPath,
      'extension': normalizedExtension,
      'fileSize': fileSize,
      'sha256': sha256,
      'gitBlobSha': gitBlobSha,
      'chapterNumber': chapterNumber,
      'chapterLabel': chapterLabel,
    };
  }

  factory BookAttachment.fromJson(
    Map<String, dynamic> json,
  ) {
    final size = json['fileSize'];

    if (size is! int || size < 0) {
      throw const FormatException(
        'Invalid attachment file size.',
      );
    }

    final bookId = json['bookId']?.toString().trim() ?? '';
    final fileName = json['fileName']?.toString() ?? '';
    final sourcePath = json['sourcePath']?.toString() ?? '';
    final repositoryPath =
        json['repositoryPath']?.toString() ?? '';

    if (bookId.isEmpty ||
        fileName.trim().isEmpty ||
        repositoryPath.trim().isEmpty) {
      throw const FormatException(
        'Required attachment metadata is missing.',
      );
    }

    final chapter = json['chapterNumber'];

    return BookAttachment(
      attachmentId:
          json['attachmentId']?.toString() ?? '',
      bookId: bookId.toUpperCase(),
      type: BookAttachmentTypeExtension.fromKey(
        json['type']?.toString() ?? '',
      ),
      fileName: fileName,
      sourcePath: sourcePath,
      repositoryPath: repositoryPath,
      extension: json['extension']?.toString() ?? '',
      fileSize: size,
      sha256: json['sha256']?.toString(),
      gitBlobSha: json['gitBlobSha']?.toString(),
      chapterNumber: chapter is int ? chapter : null,
      chapterLabel: json['chapterLabel']?.toString(),
    );
  }
}
