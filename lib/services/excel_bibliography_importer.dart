
import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../data/catalog_database.dart';

class ExcelBibliographyImporter {
  ExcelBibliographyImporter._();

  static final ExcelBibliographyImporter instance =
      ExcelBibliographyImporter._();

  static const Map<String, String> _clearAliases = {
    'translatedtitle': 'title',
    'title': 'title',
    'persiantitle': 'persianTitle',
    'author': 'author',
    'authorcompiler': 'author',
    'translator': 'translator',
    'editor': 'editor',
    'edition': 'edition',
    'printingnumber': 'printingNumber',
    'printingno': 'printingNumber',
    'series': 'series',
    'volumenumber': 'volumeNumber',
    'volume': 'volumeNumber',
    'publisher': 'publisher',
    'publicationplace': 'publicationPlace',
    'publicationyear': 'publicationYear',
    'year': 'publicationYear',
    'pagecount': 'pageCount',
    'pages': 'pageCount',
    'isbn': 'isbn',
    'subjects': 'subjects',
    'subject': 'subjects',
    'subjectcategory': 'subjectCategories',
    'subjectcategories': 'subjectCategories',
    'hashtags': 'hashtags',
    'hashtag': 'hashtags',
    'summary': 'summary',
    'booksummary': 'summary',
    'pdfassetpath': 'pdfAssetPath',
    'pdfremoteid': 'pdfRemoteId',
    'coverimagepath': 'coverImagePath',
    'status': 'status',
    'sourcepage': 'sourcePage',
    'audiobookattachmentpath': 'audiobookAssetPath',
    'audiobookassetpath': 'audiobookAssetPath',
    'audiopath': 'audiobookAssetPath',
    // Persian aliases accepted in the Clear Fields cell.
    'عنوانترجمه': 'title',
    'عنوانفارسی': 'persianTitle',
    'نویسنده': 'author',
    'نویسندهگردآورنده': 'author',
    'مترجم': 'translator',
    'ویراستار': 'editor',
    'ویرایش': 'edition',
    'نوبتچاپ': 'printingNumber',
    'فروست': 'series',
    'شمارهجلد': 'volumeNumber',
    'ناشر': 'publisher',
    'محلنشر': 'publicationPlace',
    'سالانتشار': 'publicationYear',
    'تعدادصفحات': 'pageCount',
    'شابک': 'isbn',
    'موضوع': 'subjects',
    'موضوعات': 'subjects',
    'دستهموضوعی': 'subjectCategories',
    'دستهبندیموضوعی': 'subjectCategories',
    'دستههایموضوعی': 'subjectCategories',
    'دستهبندیموضوعات': 'subjectCategories',
    'هشتگ': 'hashtags',
    'هشتگها': 'hashtags',
    'کلیدواژه': 'hashtags',
    'کلیدواژهها': 'hashtags',
    'خلاصه': 'summary',
    'خلاصهکتاب': 'summary',
    'مسیرفایلpdf': 'pdfAssetPath',
    'شناسهpdfآنلاین': 'pdfRemoteId',
    'مسیرتصویرجلد': 'coverImagePath',
    'وضعیت': 'status',
    'صفحهمنبع': 'sourcePage',
    'مسیرپیوستصوتی': 'audiobookAssetPath',
    'مسیرفایلصوتی': 'audiobookAssetPath',
  };

  static const Map<String, String> _textColumns = {
    'author': 'author',
    'translator': 'translator',
    'editor': 'editor',
    'edition': 'edition',
    'printingNumber': 'printing_number',
    'series': 'series',
    'volumeNumber': 'volume_number',
    'publisher': 'publisher',
    'publicationPlace': 'publication_place',
    'isbn': 'isbn',
    'subjects': 'subjects',
    'subjectCategories': 'subject_categories',
    'hashtags': 'hashtags',
    'summary': 'summary_text',
    'pdfAssetPath': 'pdf_asset_path',
    'pdfRemoteId': 'pdf_remote_id',
    'coverImagePath': 'cover_image_path',
    'status': 'status',
    'audiobookAssetPath': 'audiobook_asset_path',
  };

  Future<int> importRows(
    List<Map<String, String>> records,
  ) async {
    if (records.isEmpty) return 0;

    final db = await CatalogDatabase.instance.database;

    await _ensureOptionalColumns(db);

    final seenBookIds = <String>{};

    for (final record in records) {
      final bookId = _value(record, 'bookId').toUpperCase();

      if (bookId.isEmpty) {
        throw StateError('A row has an empty Book ID.');
      }

      if (!seenBookIds.add(bookId)) {
        throw StateError(
          'Duplicate Book ID in import data: $bookId',
        );
      }

      _resolveLanguageCode(record, bookId);
    }

    return db.transaction<int>((txn) async {
      var importedCount = 0;

      for (final record in records) {
        await _importOne(txn, record);
        importedCount++;
      }

      return importedCount;
    });
  }

  Future<void> _ensureOptionalColumns(
    DatabaseExecutor db,
  ) async {
    final info = await db.rawQuery(
      'PRAGMA table_info(editions)',
    );

    final existing = info
        .map((row) => row['name'] as String)
        .toSet();

    const optionalColumns = <String, String>{
      'isbn': 'TEXT',
      'edition': 'TEXT',
      'printing_number': 'TEXT',
      'series': 'TEXT',
      'volume_number': 'TEXT',
      'hashtags': 'TEXT',
      'status': 'TEXT',
      'subject_categories': 'TEXT',
      'sync_clear_fields': 'TEXT',
    };

    for (final entry in optionalColumns.entries) {
      if (existing.contains(entry.key)) continue;

      await db.execute(
        'ALTER TABLE editions ADD COLUMN '
        '${entry.key} ${entry.value}',
      );
    }
  }

  Future<void> _importOne(
    Transaction txn,
    Map<String, String> record,
  ) async {
    final bookId = _value(record, 'bookId').toUpperCase();
    final title = _value(record, 'translatedTitle');
    final persianTitle = _value(record, 'persianTitle');

    final languageCode = _resolveLanguageCode(
      record,
      bookId,
    );

    final languageName = _value(record, 'language');

    await txn.rawInsert(
      '''
      INSERT INTO languages(code, name)
      VALUES(?, ?)
      ON CONFLICT(code) DO UPDATE SET
        name = CASE
          WHEN excluded.name IS NOT NULL
            AND TRIM(excluded.name) <> ''
          THEN excluded.name
          ELSE languages.name
        END
      ''',
      [
        languageCode,
        languageName.isEmpty ? languageCode : languageName,
      ],
    );

    final existingRows = await txn.query(
      'editions',
      where: 'catalog_id = ?',
      whereArgs: [bookId],
      limit: 1,
    );

    final existing = existingRows.isEmpty
        ? null
        : existingRows.first;

    // Internal database IDs are implementation details, not Excel keys.
    // Book ID is the sole import identity; preserve internal IDs on updates.
    final recordId = existing != null
        ? existing['id'] as String
        : _newId(languageCode, 'edition');

    final existingWorkId = existing?['work_id'] as String?;
    final workId = existingWorkId != null && existingWorkId.trim().isNotEmpty
        ? existingWorkId
        : await _findOrCreateWork(txn, persianTitle);

    final workRows = await txn.query(
      'works',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [workId],
      limit: 1,
    );

    final clearFields = _clearFields(record);

    if (workRows.isEmpty) {
      await txn.insert(
        'works',
        {
          'id': workId,
          'persian_title':
              persianTitle.isEmpty ? null : persianTitle,
        },
      );
    } else if (persianTitle.isNotEmpty ||
        clearFields.contains('persianTitle')) {
      await txn.update(
        'works',
        {
          'persian_title':
              clearFields.contains('persianTitle')
                  ? null
                  : persianTitle,
        },
        where: 'id = ?',
        whereArgs: [workId],
      );
    }

    final values = <String, Object?>{
      'language_code': languageCode,
      'work_id': workId,
      // Preserve the clear instruction for the next Android sync snapshot.
      'sync_clear_fields': clearFields.isEmpty ? null : clearFields.join(','),
    };
    if (existing == null) {
      // The schema requires a title. Do not add a second validation rule;
      // use Book ID as a safe visible placeholder when Excel title is blank.
      values['title'] = title.isEmpty ? bookId : title;
    } else if (title.isNotEmpty || clearFields.contains('title')) {
      values['title'] = clearFields.contains('title') ? bookId : title;
    }

    for (final entry in _textColumns.entries) {
      var value = _value(record, entry.key);

      if (const {
        'author',
        'translator',
        'editor',
        'publisher',
        'publicationPlace',
        'subjects',
        'subjectCategories',
      }.contains(entry.key)) {
        value = _normaliseSlashSeparatedValues(value);
      } else if (entry.key == 'hashtags') {
        value = _normaliseHashtags(value);
      }
      final shouldClear = clearFields.contains(entry.key);

      if (existing == null) {
        values[entry.value] =
            shouldClear || value.isEmpty ? null : value;
      } else if (shouldClear) {
        values[entry.value] = null;
      } else if (value.isNotEmpty) {
        values[entry.value] = value;
      }
    }

    _applyNumberField(
      values, existing, record, clearFields,
      'publicationYear', 'publication_year',
    );

    _applyNumberField(
      values, existing, record, clearFields,
      'pageCount', 'page_count',
    );

    _applyNumberField(
      values, existing, record, clearFields,
      'sourcePage', 'source_page',
    );

    if (existing != null) {
      await txn.update(
        'editions',
        values,
        where: 'id = ?',
        whereArgs: [recordId],
      );
      return;
    }

    await txn.insert(
      'editions',
      {
        'id': recordId,
        'catalog_id': bookId,
        ...values,
      },
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<String> _findOrCreateWork(
    Transaction txn,
    String persianTitle,
  ) async {
    if (persianTitle.isNotEmpty) {
      final rows = await txn.query(
        'works',
        columns: ['id'],
        where: 'persian_title = ?',
        whereArgs: [persianTitle],
        limit: 1,
      );

      if (rows.isNotEmpty) {
        return rows.first['id'] as String;
      }
    }

    final workId = _newId('work', 'work');

    await txn.insert(
      'works',
      {
        'id': workId,
        'persian_title':
            persianTitle.isEmpty ? null : persianTitle,
      },
    );

    return workId;
  }

  void _applyNumberField(
    Map<String, Object?> values,
    Map<String, Object?>? existing,
    Map<String, String> record,
    Set<String> clearFields,
    String inputKey,
    String databaseColumn,
  ) {
    final raw = _value(record, inputKey);
    final shouldClear = clearFields.contains(inputKey);

    if (shouldClear) {
      values[databaseColumn] = null;
      return;
    }

    if (raw.isEmpty) return;

    // Non-Book-ID fields are not import blockers. Keep the existing value
    // when a supplied numeric cell is not parseable; new rows remain null.
    final parsed = int.tryParse(raw.trim());
    if (parsed != null) values[databaseColumn] = parsed;
  }

  /// Multi-value Excel cells use slash as the only list separator.
  /// Names and phrases remain intact; each item is trimmed and de-duplicated.
  String _normaliseSlashSeparatedValues(String value) {
    final seen = <String>{};
    final result = <String>[];

    for (final item in value.split('/')) {
      final cleaned = item
          .replaceAll('\u200c', ' ')
          .trim()
          .replaceAll(RegExp(r'\s+'), ' ');
      if (cleaned.isEmpty) continue;

      final key = cleaned.toLowerCase();
      if (seen.add(key)) result.add(cleaned);
    }

    return result.join(' / ');
  }

  String _normaliseHashtags(String value) {
    final seen = <String>{};
    final result = <String>[];

    for (final item in value.split(RegExp(r'[\s,،;؛|\n]+'))) {
      var cleaned = item.trim();

      if (cleaned.startsWith('#')) {
        cleaned = cleaned.substring(1);
      }

      if (cleaned.isEmpty) continue;

      if (seen.add(cleaned.toLowerCase())) {
        result.add('#$cleaned');
      }
    }

    return result.join(' ');
  }


  String _resolveLanguageCode(
    Map<String, String> record,
    String bookId,
  ) {
    final normalizedId = bookId.trim().toUpperCase();

    final match = RegExp(
      r'^([A-Z]{2,8})(\d{4})$',
    ).firstMatch(normalizedId);

    if (match == null) {
      throw FormatException(
        'Invalid Book ID "$bookId". '
        'Expected a language prefix followed by four digits.',
      );
    }

    // Language codes are supplied by Excel when available. There is no
    // hard-coded language/prefix registry: new language prefixes are accepted.
    // If Excel omits languageCode, the Book ID prefix is used as the code.
    final suppliedCode = _value(record, 'languageCode').toLowerCase();
    final prefix = match.group(1)!.toLowerCase();
    return suppliedCode.isNotEmpty ? suppliedCode : prefix;
  }

  Set<String> _clearFields(
    Map<String, String> record,
  ) {
    final raw = _value(record, 'clearFields');

    if (raw.isEmpty) return <String>{};

    final result = <String>{};

    for (final item in raw.split(
      RegExp(r'[,;|،؛\n]+'),
    )) {
      final key = _normalise(item);
      final mapped = _clearAliases[key];

      if (mapped == null) {
        throw FormatException(
          'Unknown clearFields item "$item". Use a supported field name.',
        );
      }

      result.add(mapped);
    }

    return result;
  }

  String _value(
    Map<String, String> record,
    String key,
  ) {
    return (record[key] ?? '').trim();
  }

  String _normalise(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll('ي', 'ی')
        .replaceAll('ك', 'ک')
        .replaceAll('\u200c', '')
        .replaceAll(
          RegExp(r'[\s_\-./\\()،,:;؛؟]+'),
          '',
        );
  }

  String _newId(String prefix, String type) {
    final timestamp =
        DateTime.now().microsecondsSinceEpoch.toRadixString(16);

    final random = Random.secure();

    final randomPart = List.generate(
      4,
      (_) => random.nextInt(1 << 32)
          .toRadixString(16)
          .padLeft(8, '0'),
    ).join();

    return '$prefix-$type-$timestamp$randomPart';
  }
}
