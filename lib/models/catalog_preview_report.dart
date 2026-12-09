
class CatalogPreviewReport {
  final int totalRecords;
  final List<String> validBookIds;
  final List<String> invalidBookIds;
  final List<String> duplicateBookIds;
  final List<String> detectedPrefixes;
  final List<String> newPrefixes;
  final List<String> warnings;
  final List<String> errors;
  final Map<String, int> attachmentCounts;
  final List<String> missingAttachmentFolders;

  const CatalogPreviewReport({
    required this.totalRecords,
    required this.validBookIds,
    required this.invalidBookIds,
    required this.duplicateBookIds,
    required this.detectedPrefixes,
    required this.newPrefixes,
    required this.warnings,
    required this.errors,
    required this.attachmentCounts,
    required this.missingAttachmentFolders,
  });

  int get validCount => validBookIds.length;

  int get invalidCount => invalidBookIds.length;

  int get duplicateCount => duplicateBookIds.length;

  int get newLanguageCount => newPrefixes.length;

  int get totalAttachments => attachmentCounts.values.fold(
        0,
        (total, count) => total + count,
      );

  bool get hasErrors => errors.isNotEmpty;

  bool get canProceed =>
      !hasErrors &&
      invalidBookIds.isEmpty &&
      duplicateBookIds.isEmpty;

  Map<String, dynamic> toJson() {
    return {
      'totalRecords': totalRecords,
      'validBookIds': validBookIds,
      'invalidBookIds': invalidBookIds,
      'duplicateBookIds': duplicateBookIds,
      'detectedPrefixes': detectedPrefixes,
      'newPrefixes': newPrefixes,
      'warnings': warnings,
      'errors': errors,
      'attachmentCounts': attachmentCounts,
      'missingAttachmentFolders': missingAttachmentFolders,
    };
  }
}

