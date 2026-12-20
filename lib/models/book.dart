import '../services/pdf_source.dart';

/// One translated edition. Several editions can point to the same original work.
class Book {
  const Book({
    required this.id,
    required this.title,
    this.catalogId,
    this.originalTitle,
    this.persianTitle,
    this.language,
    this.languageCode,
    this.translator,
    this.author,
    this.editor,
    this.edition,
    this.printingNumber,
    this.series,
    this.volumeNumber,
    this.publisher,
    this.isbn,
    this.publicationPlace,
    this.publicationYear,
    this.pageCount,
    this.sourcePage,
    this.pdfSource,
    this.textAssetPath,
    this.audiobookAssetPath,
    this.coverImagePath,
    this.summaryText,
    this.subjects,
    this.hashtags,
    this.subjectCategories,
    this.status,
  });

  /// Internal database identifier.
  ///
  /// This ID remains unchanged to preserve database relations,
  /// saved summaries, and existing PDF mappings.
  final String id;

  /// Four-digit public catalog identifier, such as AR0001 or EN0001.
  final String? catalogId;

  final String title;
  final String? originalTitle;
  final String? persianTitle;
  final String? language;
  final String? languageCode;
  final String? translator;
  final String? author;
  final String? editor;
  final String? edition;
  final String? printingNumber;
  final String? series;
  final String? volumeNumber;
  final String? publisher;
  final String? isbn;
  final String? publicationPlace;
  final int? publicationYear;
  final int? pageCount;
  final int? sourcePage;
  final PdfSource? pdfSource;
  final String? textAssetPath;

  /// Local audiobook asset path for this translated edition.
  final String? audiobookAssetPath;

  /// Local cover asset now; can be mapped to a remote image URL in a later release.
  final String? coverImagePath;

  /// User-editable summary for this specific translated edition.
  final String? summaryText;

  /// Bibliographic subjects, usually separated by commas.
  final String? subjects;

  /// Bibliographic hashtags, usually written with # and separated by spaces.
  final String? hashtags;
  
  /// Dynamic subject categories assigned to this edition.
final String? subjectCategories;

  /// Administrative record status imported from the workbook.
  final String? status;
}
