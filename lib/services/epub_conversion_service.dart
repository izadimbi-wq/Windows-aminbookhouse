import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:betto_pdfium/betto_pdfium.dart' as pdfium;
import 'package:xml/xml.dart';

/// A small, platform-independent EPUB 3 generator and DOCX text reader.
///
/// This service deliberately has no dependency on the catalog database,
/// Android synchronization, Excel import/export, or UI code.
class EpubConversionService {
  EpubConversionService._();

  /// Reads the main document from a DOCX file and creates an EPUB 3 archive.
  ///
  /// The first version preserves paragraph text and Word heading levels.
  /// Embedded DOCX images, tables, footnotes, and complex page layouts are not
  /// yet imported; they require a separate relationship/media pass.
  static Uint8List convertDocxToEpub({
    required Uint8List docxBytes,
    required String bookTitle,
    String? author,
    String language = 'fa',
    bool? rightToLeft,
  }) {
    final docx = ZipDecoder().decodeBytes(docxBytes);
    final documentFile = _findFile(docx, 'word/document.xml');
    if (documentFile == null) {
      throw const FormatException('فایل DOCX معتبر نیست یا متن اصلی آن پیدا نشد.');
    }

    final xmlBytes = _asBytes(documentFile.content);
    final document = XmlDocument.parse(utf8.decode(xmlBytes));
    final paragraphs = <EpubParagraph>[];

    for (final element in document.descendants.whereType<XmlElement>()) {
      if (element.name.local != 'p') continue;

      final text = _paragraphText(element).trim();
      if (text.isEmpty) continue;

      final styleElement = element.descendants
          .whereType<XmlElement>()
          .where((node) => node.name.local == 'pStyle')
          .firstOrNull;
      final styleValue = styleElement?.attributes
          .where((attribute) => attribute.name.local == 'val')
          .map((attribute) => attribute.value)
          .firstOrNull;
      final headingLevel = _headingLevel(styleValue);

      paragraphs.add(EpubParagraph(text: text, headingLevel: headingLevel));
    }

    if (paragraphs.isEmpty) {
      throw const FormatException('متن قابل تبدیل در فایل Word پیدا نشد.');
    }

    return createEpub(
      title: bookTitle,
      author: author,
      language: language,
      rightToLeft: rightToLeft ?? _isRtlLanguage(language),
      paragraphs: paragraphs,
    );
  }


  /// Extracts selectable text from a PDF and creates an EPUB 3 archive.
  ///
  /// Scanned/image-only PDFs are reported explicitly; OCR is not performed.
  static Future<Uint8List> convertPdfToEpub({
    required Uint8List pdfBytes,
    required String bookTitle,
    String? author,
    String language = 'fa',
    bool? rightToLeft,
  }) async {
    if (pdfBytes.length < 5 ||
        pdfBytes[0] != 0x25 ||
        pdfBytes[1] != 0x50 ||
        pdfBytes[2] != 0x44 ||
        pdfBytes[3] != 0x46 ||
        pdfBytes[4] != 0x2D) {
      throw const FormatException('فایل انتخاب‌شده PDF معتبر نیست.');
    }

    final document = await pdfium.PdfDocument.fromBytes(pdfBytes);
    try {
      final metadata = await document.getMetadata();
      final paragraphs = <EpubParagraph>[];
      var pagesWithText = 0;

      await for (final page in document.extractPlainText()) {
        if (!page.hasTextLayer) continue;
        final pageText = page.text.trim();
        if (pageText.isEmpty) continue;

        pagesWithText++;
        paragraphs.addAll(_pdfTextToParagraphs(pageText));
      }

      if (paragraphs.isEmpty) {
        throw const FormatException(
          'در این PDF متن قابل انتخاب پیدا نشد. احتمالاً فایل اسکن‌شده یا تصویری است؛ برای چنین فایل‌هایی باید قابلیت OCR جداگانه اضافه شود.',
        );
      }

      final pdfAuthor = author?.trim().isNotEmpty == true
          ? author!.trim()
          : metadata.author?.trim();

      return createEpub(
        title: bookTitle,
        author: pdfAuthor?.isEmpty == true ? null : pdfAuthor,
        language: language,
        rightToLeft: rightToLeft ?? _isRtlLanguage(language),
        paragraphs: paragraphs,
      );
    } finally {
      await document.close();
    }
  }

  static List<EpubParagraph> _pdfTextToParagraphs(String pageText) {
    final normalized = pageText
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAll('\u0000', '')
        .trim();

    if (normalized.isEmpty) return const [];

    final blocks = normalized.split(RegExp(r'\n[\\t ]*\n+'));
    final result = <EpubParagraph>[];
    for (final block in blocks) {
      final text = block
          .replaceAll(RegExp(r'[\\t ]*\n[\\t ]*'), ' ')
          .replaceAll(RegExp(r'\\s+'), ' ')
          .trim();
      if (text.isNotEmpty) {
        result.add(EpubParagraph(text: text));
      }
    }
    return result;
  }

  /// Creates an EPUB 3 file from already-extracted paragraphs.
  ///
  /// A paragraph with [EpubParagraph.headingLevel] from 1 to 6 becomes a
  /// semantic XHTML heading and is included in the navigation document.
  static Uint8List createEpub({
    required String title,
    required List<EpubParagraph> paragraphs,
    String? author,
    String language = 'fa',
    bool rightToLeft = false,
  }) {
    final cleanTitle = title.trim().isEmpty ? 'Untitled' : title.trim();
    final identifier = 'urn:aminbookhouse:${DateTime.now().toUtc().microsecondsSinceEpoch}';
    final direction = rightToLeft ? 'rtl' : 'ltr';
    final escapedTitle = _xmlEscape(cleanTitle);
    final escapedAuthor = _xmlEscape((author ?? '').trim());

    final chapterBody = StringBuffer();
    final navigationItems = <String>[];
    var headingIndex = 0;

    for (final paragraph in paragraphs) {
      final text = _xmlEscape(paragraph.text);
      final level = paragraph.headingLevel;
      if (level != null && level >= 1 && level <= 6) {
        headingIndex++;
        final headingId = 'heading-$headingIndex';
        chapterBody.writeln('<h$level id="$headingId">$text</h$level>');
        navigationItems.add(
          '<li><a href="chapter-1.xhtml#$headingId">$text</a></li>',
        );
      } else {
        chapterBody.writeln('<p>$text</p>');
      }
    }

    final navItems = navigationItems.isEmpty
        ? '<li><a href="chapter-1.xhtml">${_xmlEscape(cleanTitle)}</a></li>'
        : navigationItems.join('\n');

    final chapterXhtml = '''<?xml version="1.0" encoding="UTF-8"?>
<html xmlns="http://www.w3.org/1999/xhtml" xml:lang="${_xmlEscape(language)}" lang="${_xmlEscape(language)}" dir="$direction">
<head>
  <title>$escapedTitle</title>
  <link rel="stylesheet" type="text/css" href="styles/book.css" />
</head>
<body dir="$direction">
  <section epub:type="bodymatter" xmlns:epub="http://www.idpf.org/2007/ops">
${chapterBody.toString()}
  </section>
</body>
</html>''';

    final navXhtml = '''<?xml version="1.0" encoding="UTF-8"?>
<html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops" xml:lang="${_xmlEscape(language)}" lang="${_xmlEscape(language)}" dir="$direction">
<head><title>فهرست مطالب</title></head>
<body>
  <nav epub:type="toc" id="toc">
    <h1>فهرست مطالب</h1>
    <ol>$navItems</ol>
  </nav>
</body>
</html>''';

    final authorMetadata = escapedAuthor.isEmpty
        ? ''
        : '<dc:creator>$escapedAuthor</dc:creator>';

    final packageOpf = '''<?xml version="1.0" encoding="UTF-8"?>
<package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="book-id" xml:lang="${_xmlEscape(language)}" dir="$direction">
  <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
    <dc:identifier id="book-id">${_xmlEscape(identifier)}</dc:identifier>
    <dc:title>$escapedTitle</dc:title>
    $authorMetadata
    <dc:language>${_xmlEscape(language)}</dc:language>
    <meta property="dcterms:modified">${_modifiedUtc()}</meta>
  </metadata>
  <manifest>
    <item id="chapter-1" href="chapter-1.xhtml" media-type="application/xhtml+xml" />
    <item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" properties="nav" />
    <item id="css" href="styles/book.css" media-type="text/css" />
  </manifest>
  <spine>
    <itemref idref="chapter-1" />
  </spine>
</package>''';

    const css = '''html { direction: inherit; }
body { margin: 5%; line-height: 1.8; text-align: start; }
p { margin: 0 0 1em 0; text-indent: 1em; }
h1, h2, h3, h4, h5, h6 { line-height: 1.4; page-break-after: avoid; }
''';

    final archive = Archive();
    final mimetype = utf8.encode('application/epub+zip');
    archive.addFile(ArchiveFile('mimetype', mimetype.length, mimetype));
    _addTextFile(archive, 'META-INF/container.xml', '''<?xml version="1.0" encoding="UTF-8"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
  <rootfiles><rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml" /></rootfiles>
</container>''');
    _addTextFile(archive, 'OEBPS/content.opf', packageOpf);
    _addTextFile(archive, 'OEBPS/nav.xhtml', navXhtml);
    _addTextFile(archive, 'OEBPS/chapter-1.xhtml', chapterXhtml);
    _addTextFile(archive, 'OEBPS/styles/book.css', css);

    final encoded = ZipEncoder().encode(archive);
    if (encoded == null || encoded.isEmpty) {
      throw StateError('ساخت فایل EPUB ناموفق بود.');
    }
    return Uint8List.fromList(encoded);
  }

  static ArchiveFile? _findFile(Archive archive, String name) {
    for (final file in archive.files) {
      if (file.name == name && file.isFile) return file;
    }
    return null;
  }

  static Uint8List _asBytes(dynamic content) {
    if (content is Uint8List) return content;
    if (content is List<int>) return Uint8List.fromList(content);
    throw const FormatException('ساختار داخلی فایل Word قابل خواندن نیست.');
  }

  static String _paragraphText(XmlElement paragraph) {
    final result = StringBuffer();
    for (final node in paragraph.descendants.whereType<XmlElement>()) {
      if (node.name.local == 't') {
        result.write(node.innerText);
      } else if (node.name.local == 'tab') {
        result.write('\t');
      } else if (node.name.local == 'br' || node.name.local == 'cr') {
        result.write(' ');
      }
    }
    return result.toString();
  }

  static int? _headingLevel(String? style) {
    if (style == null) return null;
    final match = RegExp(r'heading\s*([1-6])', caseSensitive: false)
        .firstMatch(style.replaceAll('_', ' '));
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  static bool _isRtlLanguage(String language) {
    final code = language.toLowerCase().split(RegExp(r'[-_]')).first;
    return const {'fa', 'ar', 'ur', 'ps', 'ku', 'he', 'sd', 'ug'}.contains(code);
  }

  static String _xmlEscape(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  static String _modifiedUtc() =>
      DateTime.now().toUtc().toIso8601String().split('.').first + 'Z';

  static void _addTextFile(Archive archive, String path, String content) {
    final bytes = utf8.encode(content);
    archive.addFile(ArchiveFile(path, bytes.length, bytes));
  }
}

class EpubParagraph {
  const EpubParagraph({required this.text, this.headingLevel});

  final String text;
  final int? headingLevel;
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull {
    final iterator = this.iterator;
    return iterator.moveNext() ? iterator.current : null;
  }
}
