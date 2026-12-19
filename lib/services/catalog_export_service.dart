import 'dart:typed_data';

import 'package:excel_community/excel_community.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/book.dart';

/// Creates consistent, print-ready reports from the exact filtered result set.
class CatalogExportService {
  static const _navy = '#17324D';

  static String? _clean(String? value) {
    final cleaned = value?.trim();
    return cleaned == null || cleaned.isEmpty ? null : cleaned;
  }

  /// Source Page and Original Title are intentionally excluded.
  static List<String> _headers() => const [
        'Book ID',
        'Title',
        'Persian Title',
        'Language',
        'Author',
        'Translator',
        'Editor',
        'Publisher',
        'Publication Place',
        'Publication Year',
        'Page Count',
        'Summary',
    'Audiobook Attachment Path',
      ];

  static List<CellValue> _excelRow(Book b) => [
        TextCellValue(_clean(b.catalogId) ?? ''),
        TextCellValue(b.title),
        TextCellValue(_clean(b.persianTitle) ?? ''),
        TextCellValue(_clean(b.language) ?? ''),
        TextCellValue(_clean(b.author) ?? ''),
        TextCellValue(_clean(b.translator) ?? ''),
        TextCellValue(_clean(b.editor) ?? ''),
        TextCellValue(_clean(b.publisher) ?? ''),
        TextCellValue(_clean(b.publicationPlace) ?? ''),
        b.publicationYear == null
            ? TextCellValue('')
            : IntCellValue(b.publicationYear!),
        b.pageCount == null ? TextCellValue('') : IntCellValue(b.pageCount!),
        TextCellValue(_clean(b.summaryText) ?? ''),
    TextCellValue(_clean(b.audiobookAssetPath) ?? '',),
      ];

  static Future<void> saveExcel(List<Book> books) async {
    final excel = Excel.createExcel();
    excel.rename('Sheet1', 'Bibliography');
    final sheet = excel['Bibliography'];

    sheet.appendRow([
      TextCellValue('AMINBOOKHOUSE | BIBLIOGRAPHY SEARCH RESULTS')
    ]);
    sheet.appendRow([TextCellValue('Records: ${books.length}')]);
    sheet.appendRow(_headers().map(TextCellValue.new).toList());

    final titleStyle = CellStyle(
      bold: true,
      fontSize: 15,
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      backgroundColorHex: ExcelColor.fromHexString(_navy),
      verticalAlign: VerticalAlign.Center,
    );

    final metaStyle = CellStyle(
      italic: true,
      fontColorHex: ExcelColor.fromHexString(_navy),
      backgroundColorHex: ExcelColor.fromHexString('#F2F5F8'),
      verticalAlign: VerticalAlign.Center,
    );

    final headerStyle = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      backgroundColorHex: ExcelColor.fromHexString(_navy),
      textWrapping: TextWrapping.WrapText,
      verticalAlign: VerticalAlign.Center,
      horizontalAlign: HorizontalAlign.Center,
    );

    final bodyStyleLtr = CellStyle(
      textWrapping: TextWrapping.WrapText,
      verticalAlign: VerticalAlign.Center,
      horizontalAlign: HorizontalAlign.Left,
    );

    final bodyStyleRtl = CellStyle(
      textWrapping: TextWrapping.WrapText,
      verticalAlign: VerticalAlign.Center,
      horizontalAlign: HorizontalAlign.Right,
    );

    final headers = _headers();

    for (var column = 0; column < headers.length; column++) {
      sheet
          .cell(CellIndex.indexByColumnRow(
              columnIndex: column, rowIndex: 0))
          .cellStyle = titleStyle;

      sheet
          .cell(CellIndex.indexByColumnRow(
              columnIndex: column, rowIndex: 1))
          .cellStyle = metaStyle;

      sheet
          .cell(CellIndex.indexByColumnRow(
              columnIndex: column, rowIndex: 2))
          .cellStyle = headerStyle;
    }

    sheet.setRowHeight(0, 28);
    sheet.setRowHeight(1, 22);
    sheet.setRowHeight(2, 34);

    for (var i = 0; i < books.length; i++) {
      final book = books[i];
      sheet.appendRow(_excelRow(book));

      final rowIndex = i + 3;
      sheet.setRowHeight(rowIndex, 34);

      final rowStyle = _isRtl(book) ? bodyStyleRtl : bodyStyleLtr;

      for (var column = 0; column < headers.length; column++) {
        sheet
            .cell(CellIndex.indexByColumnRow(
                columnIndex: column, rowIndex: rowIndex))
            .cellStyle = rowStyle;
      }
    }

    const widths = <double>[
      19,
      38,
      32,
      18,
      25,
      25,
      22,
      26,
      22,
      16,
      13,
      48,
      18, // Audiobook Attachment Path
    ];

    for (var column = 0; column < widths.length; column++) {
      sheet.setColumnWidth(column, widths[column]);
    }

    sheet.frozenRows = 3;

    if (books.isNotEmpty) {
      sheet.setAutoFilter(
        CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 2),
        CellIndex.indexByColumnRow(
          columnIndex: headers.length - 1,
          rowIndex: books.length + 2,
        ),
      );
    }

    final bytes = excel.encode();

    if (bytes == null) {
      throw StateError('Could not create Excel workbook.');
    }

    await FileSaver.instance.saveAs(
      name: 'Aminbookhouse_Bibliography_Search_Results',
      bytes: Uint8List.fromList(bytes),
      fileExtension: 'xlsx',
      mimeType: MimeType.microsoftExcel,
    );
  }

  static Future<pw.Font> _loadFont(String fileName) async {
    final data = await rootBundle.load('assets/fonts/$fileName');
    return pw.Font.ttf(data);
  }

  static Future<Map<String, pw.Font>> _loadFonts() async {
    final base = await _loadFont('NotoSans-Regular.ttf');
    final bold = await _loadFont('NotoSans-Bold.ttf');

    final result = <String, pw.Font>{
      'base': base,
      'bold': bold,

      // Persian: use a static Noto font for reliable PDF font parsing.
      'persian': await _loadFont('NotoSansArabic-Regular.ttf'),

      // Urdu
      'urdu': await _loadFont('Noto Nastaliq Urdu.ttf'),

      // Pashto
      'pashto': await _loadFont(
        'NotoNaskhArabic-VariableFont_wght.ttf',
      ),

      // Arabic and Kurdish
      'arabic': await _loadFont('NotoSansArabic-Regular.ttf'),
    };

    const optionalFonts = <String, String>{
      'bengali': 'NotoSansBengali-Regular.ttf',
      'devanagari': 'NotoSansDevanagari-Regular.ttf',
      'gujarati': 'NotoSansGujarati-Regular.ttf',
      'gurmukhi': 'NotoSansGurmukhi-Regular.ttf',
      'hebrew': 'NotoSansHebrew-Regular.ttf',
      'thai': 'NotoSansThai-Regular.ttf',
    };

    for (final entry in optionalFonts.entries) {
      try {
        result[entry.key] = await _loadFont(entry.value);
      } catch (_) {
        // Missing optional fonts must not prevent PDF export.
      }
    }

    return result;
  }

  static String _languageCode(Book book) {
    final code = _clean(book.languageCode);
    if (code != null) {
      return code.toLowerCase().replaceAll('_', '-');
    }

    final language = (_clean(book.language) ?? '').toLowerCase();

    if (language.contains('persian') || language.contains('فارسی')) {
      return 'fa';
    }
    if (language.contains('kurdish') || language.contains('کردی')) {
      return 'ku';
    }
    if (language.contains('arabic') || language.contains('عربی')) {
      return 'ar';
    }
    if (language.contains('urdu') || language.contains('اردو')) {
      return 'ur';
    }
    if (language.contains('pashto') || language.contains('پشتو')) {
      return 'ps';
    }

    return '';
  }

  static bool _isRtl(Book book) {
    final code = _languageCode(book);

    return code == 'fa' ||
        code.startsWith('fa-') ||
        code == 'ku' ||
        code.startsWith('ku-') ||
        code == 'ckb' ||
        code.startsWith('ckb-') ||
        code == 'kmr' ||
        code.startsWith('kmr-') ||
        code == 'ar' ||
        code.startsWith('ar-') ||
        code == 'ur' ||
        code.startsWith('ur-') ||
        code == 'ps' ||
        code.startsWith('ps-') ||
        code == 'sd' ||
        code == 'ug';
  }

  static pw.Font _fontForBook(
    Book book,
    Map<String, pw.Font> fonts,
  ) {
    final code = _languageCode(book);

    if (code == 'fa' || code.startsWith('fa-')) {
      return fonts['persian']!;
    }

    if (code == 'ur' || code.startsWith('ur-')) {
      return fonts['urdu']!;
    }

    if (code == 'ps' || code.startsWith('ps-')) {
      return fonts['pashto']!;
    }

    if (_isRtl(book)) {
      return fonts['arabic']!;
    }

    return fonts['base']!;
  }

  /// Detect Arabic-script content independently of the book's catalog language.
  /// This prevents missing glyphs in mixed-language titles and metadata.
  static bool _containsRtlScript(String value) =>
      RegExp(r'[\\u0590-\\u08FF\\uFB1D-\\uFEFC]').hasMatch(value);

  static pw.Font _fontForValue(
    String value,
    Book book,
    Map<String, pw.Font> fonts,
  ) {
    if (!_containsRtlScript(value)) return fonts['base']!;

    final code = _languageCode(book);
    if (code == 'ur' || code.startsWith('ur-')) return fonts['urdu']!;
    if (code == 'ps' || code.startsWith('ps-')) return fonts['pashto']!;
    if (code == 'fa' || code.startsWith('fa-')) return fonts['persian']!;
    return fonts['arabic']!;
  }

  static List<MapEntry<String, String>> _metadata(Book book) {
    final fields = <MapEntry<String, String?>>[
      MapEntry('Language', _clean(book.language)),
      MapEntry('Author', _clean(book.author)),
      MapEntry('Translator', _clean(book.translator)),
      MapEntry('Editor', _clean(book.editor)),
      MapEntry('Publisher', _clean(book.publisher)),
      MapEntry('Publication place', _clean(book.publicationPlace)),
      MapEntry('Publication year', book.publicationYear?.toString()),
      MapEntry('Pages', book.pageCount?.toString()),
      MapEntry('Book ID', _clean(book.catalogId)),
    ];

    return fields
        .where((entry) => entry.value != null && entry.value!.isNotEmpty)
        .map((entry) => MapEntry(entry.key, entry.value!))
        .toList();
  }

  static pw.TextStyle _textStyle({
    required pw.Font font,
    double size = 9,
    PdfColor? color,
  }) {
    return pw.TextStyle(
      font: font,
      fontSize: size,
      color: color,
    );
  }

  /// pw.Text is a SpanningWidget, allowing long text to continue
  /// across PDF pages instead of overflowing a single page.
  static pw.Widget _text(
    String value, {
    required pw.Font font,
    double size = 9,
    bool rtl = false,
    PdfColor? color,
  }) {
    return pw.Text(
      value,
      textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      textAlign: rtl ? pw.TextAlign.right : pw.TextAlign.left,
      style: _textStyle(
        font: font,
        size: size,
        color: color,
      ),
    );
  }

  static List<pw.Widget> _bookWidgets({
    required Book book,
    required int index,
    required Map<String, pw.Font> fonts,
  }) {
    final bold = fonts['bold']!;
    final titleRtl = _containsRtlScript(book.title);
    final titleFont = titleRtl
        ? _fontForValue(book.title, book, fonts)
        : bold;

    final widgets = <pw.Widget>[
      pw.SizedBox(height: 8),
      _text(
        '$index. ${book.title}',
        font: titleFont,
        size: 12,
        rtl: titleRtl,
        color: const PdfColor.fromInt(0xFF17324D),
      ),
      pw.SizedBox(height: 5),
    ];

    final persianTitle = _clean(book.persianTitle);
    if (persianTitle != null) {
      widgets.add(_text(
        'Persian title:',
        font: bold,
        size: 8,
      ));
      widgets.add(_text(
        persianTitle,
        font: fonts['persian']!,
        size: 9,
        rtl: true,
      ));
      widgets.add(pw.SizedBox(height: 4));
    }

    // Labels remain LTR; values follow the book language direction.
    for (final field in _metadata(book)) {
      widgets.add(_text(
        field.key,
        font: bold,
        size: 8,
        color: PdfColors.grey700,
      ));

      widgets.add(_text(
        field.value,
        font: _fontForValue(field.value, book, fonts),
        size: 8.5,
        rtl: _containsRtlScript(field.value),
      ));

      widgets.add(pw.SizedBox(height: 3));
    }

    // Summary is intentionally excluded from PDF output.
    // Summary remains available in Excel export.

    widgets.add(pw.SizedBox(height: 8));
    widgets.add(pw.Divider(
      color: const PdfColor.fromInt(0xFFD9E0E7),
      thickness: 0.6,
    ));

    return widgets;
  }

  static Future<Uint8List> _pdfBytes(List<Book> books) async {
    if (books.isEmpty) {
      throw StateError('There are no records to export.');
    }

    final fonts = await _loadFonts();
    final document = pw.Document();

    final fallbackFonts = fonts.entries
        .where((entry) =>
            entry.key != 'base' && entry.key != 'bold')
        .map((entry) => entry.value)
        .toList();

    final theme = pw.ThemeData.withFont(
      base: fonts['base']!,
      bold: fonts['bold']!,
      fontFallback: fallbackFonts,
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(34, 38, 34, 38),
        theme: theme,
        maxPages: books.length * 20 + 100,

        header: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 9),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(
                color: PdfColor.fromInt(0xFFC6A45A),
                width: 1.2,
              ),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'AMINBOOKHOUSE',
                style: pw.TextStyle(
                  font: fonts['bold'],
                  fontSize: 10,
                  color: const PdfColor.fromInt(0xFF17324D),
                ),
              ),
              pw.Text(
                'BIBLIOGRAPHY SEARCH RESULTS',
                style: _textStyle(
                  font: fonts['base']!,
                  size: 8,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ),
        ),

        footer: (context) => pw.Container(
          alignment: pw.Alignment.center,
          padding: const pw.EdgeInsets.only(top: 8),
          child: pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(
              fontSize: 8,
              color: PdfColors.grey700,
            ),
          ),
        ),

        build: (context) {
          final content = <pw.Widget>[
            pw.SizedBox(height: 12),
            pw.Text(
              'Search report',
              style: pw.TextStyle(
                font: fonts['bold'],
                fontSize: 18,
                color: const PdfColor.fromInt(0xFF17324D),
              ),
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              'Total records: ${books.length}',
              style: const pw.TextStyle(
                fontSize: 9,
                color: PdfColors.grey700,
              ),
            ),
            pw.SizedBox(height: 10),
          ];

          for (var i = 0; i < books.length; i++) {
            content.addAll(_bookWidgets(
              book: books[i],
              index: i + 1,
              fonts: fonts,
            ));
          }

          return content;
        },
      ),
    );

    final bytes = await document.save();
    return Uint8List.fromList(bytes);
  }

  static Future<void> savePdf(List<Book> books) async {
    final bytes = await _pdfBytes(books);

    await FileSaver.instance.saveAs(
      name: 'Aminbookhouse_Bibliography_Search_Results',
      bytes: bytes,
      fileExtension: 'pdf',
      mimeType: MimeType.pdf,
    );
  }

  static Future<void> printResults(List<Book> books) async {
    final bytes = await _pdfBytes(books);
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }
}
