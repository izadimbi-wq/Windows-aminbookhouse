
import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../data/catalog_database.dart';

class ExcelBibliographyImporter {
  ExcelBibliographyImporter._();

  static final ExcelBibliographyImporter instance =
      ExcelBibliographyImporter._();

  static const Map<String, String> _prefixToLanguage = {
    'AR': 'ar',
    'EN': 'en',
    'FA': 'fa',
    'UR': 'ur',
    'TR': 'tr',
    'KK': 'kk',
    'HA': 'ha',
    'SW': 'sw',
    'PS': 'ps',
    'KU': 'ku',
    'KS': 'ku-sor',
    'SQ': 'sq',
    'DE': 'de',
    'ES': 'es',
    'IT': 'it',
    'SV': 'sv',
    'MS': 'ms',
    'BN': 'bn',
    'BS': 'bs',
    'AZ': 'az',
    'TH': 'th',
    'ZH': 'zh',
    'RU': 'ru',
    'FR': 'fr',
    'HI': 'hi',
    'PT': 'pt',
    'EL': 'el',
  };

  static const Map<String, String> _clearAliases = {
    'translatedtitle': 'title',
    'title': 'title',
    'persiantitle': 'persianTitle',
    'author': 'author',
    'authorcompiler': 'author',
    'translator': 'translator',
    'editor': 'editor',
    'publisher': 'publisher',
    'publicationplace': 'publicationPlace',
    'publicationyear': 'publicationYear',
    'year': 'publicationYear',
    'pagecount': 'pageCount',
    'pages': 'pageCount',
    'isbn': 'isbn',
    'subjects': 'subjects',
    'subject': 'subjects',
    'hashtags': 'hashtags',
    'hashtag': 'hashtags',
    'summary': 'summary',
    'booksummary': 'summary',
    'pdfassetpath': 'pdfAssetPath',
    'pdfremot eid': 'pdfRemoteId',
    'pdfremoteid': 'pdfRemoteId',
    'coverimagepath': 'coverImagePath',
    'status': 'status',
    'sourcepage': 'sourcePage',
  };

  static const Map<String, String> _textColumns = {
    'author': 'author',
    'translator': 'translator',
    'editor': 'editor',
    'publisher': 'publisher',
    'publicationPlace': 'publication_place',
    'isbn': 'isbn',
    'subjects': 'subjects',
    'hashtags': 'hashtags',
    'summary': 'summary_text',
    'pdfAssetPath': 'pdf_asset_path',
    'pdfRemoteId': 'pdf_remote_id',
    'coverImagePath': 'cover_image_path',
    'status': 'status',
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
      final title = _value(record, 'translatedTitle');

      if (bookId.isEmpty) {
        throw StateError('A row has an empty Book ID.');
      }

      if (title.isEmpty) {
        throw StateError(
          'Book $bookId has no translated title.',
        );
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
      'hashtags': 'TEXT',
      'status': 'TEXT',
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

    final incomingRecordId = _value(record, 'recordId');
    late final String recordId;

    if (existing != null) {
      recordId = existing['id'] as String;
    } else {
      recordId = incomingRecordId.isNotEmpty
          ? incomingRecordId
          : _newId(languageCode, 'edition');

      final idConflict = await txn.query(
        'editions',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [recordId],
        limit: 1,
      );

      if (idConflict.isNotEmpty) {
        throw StateError(
          'Record ID "$recordId" already belongs to another record. '
          'Book ID: $bookId',
        );
      }
    }

    final incomingWorkId = _value(record, 'workId');
    final existingWorkId =
        existing?['work_id'] as String?;

    String workId;

    if (incomingWorkId.isNotEmpty) {
      workId = incomingWorkId;
    } else if (existingWorkId != null &&
        existingWorkId.trim().isNotEmpty) {
      workId = existingWorkId;
    } else {
      workId = await _findOrCreateWork(
        txn,
        persianTitle,
      );
    }

    final workRows = await txn.query(
      'works',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [workId],
      limit: 1,
    );

    if (workRows.isEmpty) {
      await txn.insert(
        'works',
        {
          'id': workId,
          'persian_title':
              persianTitle.isEmpty ? null : persianTitle,
        },
      );
    } else {
      final clearFields = _clearFields(record);

      if (persianTitle.isNotEmpty ||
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
    }

    final clearFields = _clearFields(record);

    final values = <String, Object?>{
      'language_code': languageCode,
      'title': title,
      'work_id': workId,
    };

    for (final entry in _textColumns.entries) {
      var value = _value(record, entry.key);

      if (entry.key == 'subjects') {
        value = _normaliseSubjects(value);
      } else if (entry.key == 'hashtags') {
        value = _normaliseHashtags(value);
      }

      final shouldClear =
          clearFields.contains(entry.key);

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
      values,
      existing,
      record,
      clearFields,
      'publicationYear',
      'publication_year',
    );

    _applyNumberField(
      values,
      existing,
      record,
      clearFields,
      'pageCount',
      'page_count',
    );

    _applyNumberField(
      values,
      existing,
      record,
      clearFields,
      'sourcePage',
      'source_page',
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

    if (existing == null) {
      if (shouldClear || raw.isEmpty) {
        values[databaseColumn] = null;
        return;
      }

      values[databaseColumn] = _parseInteger(
        raw,
        inputKey,
      );
      return;
    }

    if (shouldClear) {
      values[databaseColumn] = null;
    } else if (raw.isNotEmpty) {
      values[databaseColumn] = _parseInteger(
        raw,
        inputKey,
      );
    }
  }

  String _normaliseSubjects(String value) {
    final seen = <String>{};
    final result = <String>[];

    for (final item in value.split(RegExp(r'[,،;؛|\n]+'))) {
      final cleaned = item.trim();
      if (cleaned.isEmpty) continue;

      final key = cleaned.toLowerCase();
      if (seen.add(key)) result.add(cleaned);
    }

    return result.join(', ');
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

      final key = cleaned.toLowerCase();
      if (seen.add(key)) result.add('#$cleaned');
    }

    return result.join(' ');
  }

  int _parseInteger(String value, String field) {
    final parsed = int.tryParse(value.trim());

    if (parsed == null) {
      throw FormatException(
        'Invalid numeric value for $field: "$value".',
      );
    }

    return parsed;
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
        'Expected a language prefix followed by four digits, '
        'for example UR0001 or ARM0001.',
      );
    }

    final prefix = match.group(1)!;

    final suppliedCode = _value(
      record,
      'languageCode',
    ).toLowerCase();

    final expectedCode = _prefixToLanguage[prefix];

    // زبان‌های قدیمی: نگاشت قبلی حفظ می‌شود.
    if (expectedCode != null) {
      if (suppliedCode.isNotEmpty &&
          suppliedCode != expectedCode) {
        throw FormatException(
          'Book ID $normalizedId does not match '
          'languageCode "$suppliedCode". '
          'Expected "$expectedCode".',
        );
      }

      return expectedCode;
    }

    // زبان جدید: کد زبان باید در Excel مشخص شده باشد.
    if (suppliedCode.isEmpty) {
      throw FormatException(
        'New language prefix "$prefix" requires '
        'a Language Code. '
        'For example, ARM0001 must provide languageCode "hy".',
      );
    }

    return suppliedCode;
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

      if (mapped != null) {
        result.add(mapped);
      }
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
