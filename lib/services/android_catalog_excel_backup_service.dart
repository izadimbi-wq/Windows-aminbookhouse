import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:excel_community/excel_community.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/services.dart';

/// Read-only export of the Android catalog snapshot to the official import workbook.
class AndroidCatalogExcelBackupService {
  static const _url = 'https://raw.githubusercontent.com/izadimbi-wq/Aminbookhouse/main/assets/data/catalog_windows_sync.json';
  static const _template = 'Aminbookhouse_Bibliographical_Import.xlsx';
  static const _sheetName = 'Bibliography';

  static Future<AndroidBackupResult> exportFromGitHub() async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 25)
      ..idleTimeout = const Duration(seconds: 25);
    try {
      final request = await client.getUrl(Uri.parse(_url));
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.userAgentHeader, 'Aminbookhouse-Windows-Admin');
      final response = await request.close().timeout(const Duration(seconds: 45));
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw HttpException('دریافت اطلاعات اندروید از GitHub ناموفق بود (HTTP \${response.statusCode}).');
      }
      final decoded = jsonDecode(await response.transform(utf8.decoder).join());
      if (decoded is! Map<String, dynamic> || decoded['records'] is! List) {
        throw const FormatException('ساختار فایل همگام‌سازی اندروید معتبر نیست.');
      }
      final source = decoded['records'] as List;
      if (source.isEmpty) throw const FormatException('در فایل اندروید هیچ رکوردی پیدا نشد.');
      final records = <Map<String, dynamic>>[];
      final seen = <String>{};
      for (var i = 0; i < source.length; i++) {
        if (source[i] is! Map) throw FormatException('ساختار رکورد شماره \${i + 1} معتبر نیست.');
        final record = Map<String, dynamic>.from(source[i] as Map);
        final id = _s(record['catalogId']).toUpperCase();
        if (id.isEmpty) throw FormatException('رکورد شماره \${i + 1} شناسه کتاب ندارد.');
        if (!RegExp(r'^[A-Z]{2,8}\d{4}$').hasMatch(id)) throw FormatException('شناسه کتاب نامعتبر است: $id');
        if (!seen.add(id)) throw FormatException('شناسه کتاب تکراری است: $id');
        records.add(record);
      }
      await _saveWorkbook(records);
      return AndroidBackupResult(records.length, _s(decoded['generatedAt']));
    } finally {
      client.close(force: true);
    }
  }

  static Future<void> _saveWorkbook(List<Map<String, dynamic>> records) async {
    final data = await rootBundle.load(_template);
    final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    final excel = Excel.decodeBytes(bytes);
    final sheet = excel.tables[_sheetName];
    if (sheet == null) throw StateError('برگه $_sheetName در قالب رسمی اکسل پیدا نشد.');
    var headerRow = -1;
    final columns = <String, int>{};
    for (var r = 0; r < sheet.rows.length; r++) {
      final found = <String, int>{};
      final row = sheet.rows[r];
      for (var c = 0; c < row.length; c++) {
        final header = row[c]?.value?.toString().trim() ?? '';
        final field = _field(header);
        if (field != null) found[field] = c;
      }
      if (found.containsKey('bookId') && found.containsKey('translatedTitle')) {
        headerRow = r;
        columns.addAll(found);
        break;
      }
    }
    if (headerRow < 0) throw StateError('ستون‌های قالب رسمی اکسل قابل تشخیص نیستند.');
    while (sheet.maxRows > headerRow + 1) {
      sheet.removeRow(headerRow + 1);
    }
    final maxColumn = columns.values.reduce((a, b) => a > b ? a : b);
    final fields = List<String?>.filled(maxColumn + 1, null);
    for (final entry in columns.entries) { fields[entry.value] = entry.key; }
    for (final record in records) {
      final values = <CellValue>[];
      for (final field in fields) {
        final value = field == null ? '' : _value(record, field);
        if (value is int) { values.add(IntCellValue(value)); }
        else if (value is double) { values.add(DoubleCellValue(value)); }
        else { values.add(TextCellValue(_s(value))); }
      }
      sheet.appendRow(values);
    }
    sheet.clearAutoFilter();
    sheet.setAutoFilter(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: headerRow),
      CellIndex.indexByColumnRow(columnIndex: fields.length - 1, rowIndex: headerRow + records.length),
    );
    final output = excel.encode();
    if (output == null) throw StateError('ساخت فایل اکسل پشتیبان ناموفق بود.');
    await FileSaver.instance.saveAs(
      name: 'Aminbookhouse_Android_Catalog_Backup',
      bytes: Uint8List.fromList(output),
      fileExtension: 'xlsx',
      mimeType: MimeType.microsoftExcel,
    );
  }

  static String? _field(String header) {
    final normalized = header.trim().toLowerCase().replaceAll('ي', 'ی').replaceAll('ك', 'ک')
      .replaceAll(RegExp(r'[\s_\-./\\()،,:;؛؟]+'), '');
    const aliases = <String, String>{
      'recordid':'recordId','bookid':'bookId','شناسهکتاب':'bookId','کدکتاب':'bookId',
      'title':'translatedTitle','translatedtitle':'translatedTitle','titleintranslationlanguage':'translatedTitle','عنواندرزبانترجمه':'translatedTitle','عنوانترجمه':'translatedTitle',
      'persiantitle':'persianTitle','farsititle':'persianTitle','عنوانفارسی':'persianTitle','author':'author','authorcompiler':'author','authorcollector':'author','نویسنده':'author','نویسندهگردآورنده':'author',
      'translator':'translator','مترجم':'translator','editor':'editor','ویراستار':'editor',
      'publisher':'publisher','ناشر':'publisher','publicationplace':'publicationPlace','محلنشر':'publicationPlace',
      'publicationyear':'publicationYear','year':'publicationYear','سالانتشار':'publicationYear',
      'pagecount':'pageCount','pages':'pageCount','numberofpages':'pageCount','تعدادصفحات':'pageCount','isbn':'isbn','شابک':'isbn',
      'language':'language','booklanguage':'language','زبانکتاب':'language','languagecode':'languageCode','کدزبان':'languageCode',
      'subjects':'subjects','موضوعات':'subjects','موضوع':'subjects',
      'subjectcategories':'subjectCategories','subjectcategory':'subjectCategories',
      'hashtags':'hashtags','hashtag':'hashtags','keywords':'hashtags','keyword':'hashtags','کلیدواژهها':'hashtags','کلیدواژه‌ها':'hashtags',
      'summary':'summary','booksummary':'summary','introduction':'summary','خلاصهکتاب':'summary','خلاصه':'summary',
      'workid':'workId','pdfassetpath':'pdfAssetPath','مسیرفایلpdf':'pdfAssetPath',
      'pdfremoteid':'pdfRemoteId','coverimagepath':'coverImagePath','مسیرتصویرجلد':'coverImagePath',
      'audiobookassetpath':'audiobookAssetPath','audiobookattachmentpath':'audiobookAssetPath','مسیرپیوستصوتی':'audiobookAssetPath',
      'status':'status','وضعیت':'status','sourcepage':'sourcePage','صفحهمنبع':'sourcePage','clearfields':'clearFields',
    };
    return aliases[normalized];
  }

  static Object? _value(Map<String, dynamic> row, String field) {
    const keys = <String, String>{
      'recordId':'id','bookId':'catalogId','translatedTitle':'title','persianTitle':'persianTitle',
      'author':'author','translator':'translator','editor':'editor','publisher':'publisher',
      'publicationPlace':'publicationPlace','publicationYear':'publicationYear','pageCount':'pageCount',
      'isbn':'isbn','language':'languageName','languageCode':'languageCode','subjects':'subjects',
      'subjectCategories':'subjectCategories','hashtags':'hashtags','summary':'summaryText','workId':'workId',
      'pdfAssetPath':'pdfAssetPath','pdfRemoteId':'pdfRemoteId','coverImagePath':'coverImagePath',
      'audiobookAssetPath':'audiobookAssetPath','status':'status','sourcePage':'sourcePage',
    };
    if (field == 'clearFields') return '';
    final key = keys[field];
    return key == null ? '' : row[key];
  }

  static String _s(Object? value) => value?.toString().trim() ?? '';
}

class AndroidBackupResult {
  const AndroidBackupResult(this.recordCount, this.generatedAt);
  final int recordCount;
  final String generatedAt;
}
