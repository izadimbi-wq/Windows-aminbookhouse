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

  static const Map<String, String> _languageNames = {
    'ar': 'Arabic',
    'en': 'English',
    'fa': 'Persian',
    'ur': 'Urdu',
    'tr': 'Turkish',
    'kk': 'Kazakh',
    'ha': 'Hausa',
    'sw': 'Swahili',
    'ps': 'Pashto',
    'ku': 'Kurdish',
    'ku-sor': 'Kurdish Sorani',
    'sq': 'Albanian',
    'de': 'German',
    'es': 'Spanish',
    'it': 'Italian',
    'sv': 'Swedish',
    'ms': 'Malay',
    'bn': 'Bengali',
    'bs': 'Bosnian',
    'az': 'Azerbaijani',
    'th': 'Thai',
    'zh': 'Chinese',
    'ru': 'Russian',
    'fr': 'French',
    'hi': 'Hindi',
    'pt': 'Portuguese',
    'el': 'Greek',
  };

  Future<int> importRows(List<Map<String, String>> rows) async {
    if (rows.isEmpty) {
      throw StateError('There are no valid rows to import.');
    }

    final db = await CatalogDatabase.instance.database;

    return db.transaction<int>((txn) async {
      await _ensureImportColumns(txn);

      var importedCount = 0;
      final processedIds = <String>{};

      for (final row in rows) {
        final rawBookId = _value(row, 'bookId').toUpperCase();
        final title = _value(row, 'translatedTitle');

        if (rawBookId.isEmpty || title.isEmpty) {
          throw StateError(
            'Book ID and translated title are required.',
          );
        }

        final match =
            RegExp(r'^([A-Z]{2})(\d{4})$').firstMatch(rawBookId);

        if (match == null) {
          throw StateError(
            'Invalid Book ID "$rawBookId". '
            'Expected a two-letter prefix and four digits.',
          );
        }

        final prefix = match.group(1)!;
        final languageCode = _prefixToLanguage[prefix];

        if (languageCode == null) {
          throw StateError(
            'Unsupported Book ID prefix: $prefix',
          );
        }

        final suppliedLanguageCode =
            _value(row, 'languageCode').toLowerCase();

        if (suppliedLanguageCode.isNotEmpty &&
            suppliedLanguageCode != languageCode) {
          throw StateError(
            'Book ID $rawBookId does not match language code '
            '$suppliedLanguageCode.',
          );
        }

        if (!processedIds.add(rawBookId)) {
          throw StateError(
            'Duplicate Book ID in import: $rawBookId',
          );
        }

        final languageName = _value(row, 'language').isNotEmpty
            ? _value(row, 'language')
            : (_languageNames[languageCode] ?? languageCode);

        await txn.insert(
          'languages',
          {
            'code': languageCode,
            'name': languageName,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );

        final existingRows = await txn.query(
          'editions',
          where: 'catalog_id = ?',
          whereArgs: [rawBookId],
          limit: 1,
        );

        final existing =
            existingRows.isEmpty ? null : existingRows.first;

        final suppliedWorkId = _value(row, 'workId');
        final persianTitle = _value(row, 'persianTitle');

        String workId;

        if (suppliedWorkId.isNotEmpty) {
          workId = suppliedWorkId;
        } else if (existing != null) {
          workId = existing['work_id'] as String;
        } else if (persianTitle.isNotEmpty) {
          final matchingWorks = await txn.query(
            'works',
            columns: ['id'],
            where: 'persian_title = ?',
            whereArgs: [persianTitle],
            limit: 1,
          );

          workId = matchingWorks.isNotEmpty
              ? matchingWorks.first['id'] as String
              : 'excel-work-${rawBookId.toLowerCase()}';
        } else {
          workId = 'excel-work-${rawBookId.toLowerCase()}';
        }

        await txn.insert(
          'works',
          {
            'id': workId,
            'persian_title':
                persianTitle.isEmpty ? null : persianTitle,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );

        if (persianTitle.isNotEmpty) {
          await txn.update(
            'works',
            {'persian_title': persianTitle},
            where: 'id = ?',
            whereArgs: [workId],
          );
        }

        final internalId = existing?['id'] as String? ??
            'excel-edition-${rawBookId.toLowerCase()}';

        if (existing == null) {
          final collision = await txn.query(
            'editions',
            columns: ['id'],
            where: 'id = ?',
            whereArgs: [internalId],
            limit: 1,
          );

          if (collision.isNotEmpty) {
            throw StateError(
              'Internal ID collision for $rawBookId. '
              'No changes have been committed.',
            );
          }
        }

        final values = <String, Object?>{
          'catalog_id': rawBookId,
          'work_id': workId,
          'language_code': languageCode,
        };

        _applyTextField(
          values,
          existing,
          row,
          'title',
          'translatedTitle',
          'translatedtitle',
        );
        _applyTextField(
          values,
          existing,
          row,
          'translator',
          'translator',
          'translator',
        );
        _applyTextField(
          values,
          existing,
          row,
          'author',
          'author',
          'author',
        );
        _applyTextField(
          values,
          existing,
          row,
          'editor',
          'editor',
          'editor',
        );
        _applyTextField(
          values,
          existing,
          row,
          'publisher',
          'publisher',
          'publisher',
        );
        _applyTextField(
          values,
          existing,
          row,
          'publication_place',
          'publicationPlace',
          'publicationplace',
        );
        _applyTextField(
          values,
          existing,
          row,
          'summary_text',
          'summary',
          'summary',
        );
        _applyTextField(
          values,
          existing,
          row,
          'subjects',
          'subjects',
          'subjects',
        );
        _applyTextField(
          values,
          existing,
          row,
          'isbn',
          'isbn',
          'isbn',
        );
        _applyTextField(
          values,
          existing,
          row,
          'hashtags',
          'hashtags',
          'hashtags',
        );
        _applyTextField(
          values,
          existing,
          row,
          'pdf_asset_path',
          'pdfAssetPath',
          'pdfassetpath',
        );
        _applyTextField(
          values,
          existing,
          row,
          'pdf_remote_id',
          'pdfRemoteId',
          'pdfremoteid',
        );
        _applyTextField(
          values,
          existing,
          row,
          'cover_image_path',
          'coverImagePath',
          'coverimagepath',
        );
        _applyTextField(
          values,
          existing,
          row,
          'status',
          'status',
          'status',
        );

        _applyNumberField(
          values,
          existing,
          row,
          'publication_year',
          'publicationYear',
          'publicationyear',
          rawBookId,
        );

        _applyNumberField(
          values,
          existing,
          row,
          'page_count',
          'pageCount',
          'pagecount',
          rawBookId,
        );

        if (existing == null) {
          values['id'] = internalId;
          await txn.insert('editions', values);
        } else {
          await txn.update(
            'editions',
            values,
            where: 'id = ?',
            whereArgs: [internalId],
          );
        }

        importedCount++;
      }

      return importedCount;
    });
  }

  Future<void> _ensureImportColumns(
    DatabaseExecutor db,
  ) async {
    final info = await db.rawQuery('PRAGMA table_info(editions)');
    final existing = info
        .map((row) => row['name'] as String)
        .toSet();

    const requiredColumns = <String, String>{
      'isbn': 'TEXT',
      'hashtags': 'TEXT',
      'status': 'TEXT',
    };

    for (final entry in requiredColumns.entries) {
      if (existing.contains(entry.key)) continue;

      await db.execute(
        'ALTER TABLE editions '
        'ADD COLUMN ${entry.key} ${entry.value}',
      );
    }
  }

  void _applyTextField(
    Map<String, Object?> values,
    Map<String, Object?>? existing,
    Map<String, String> row,
    String column,
    String rowKey,
    String clearKey,
  ) {
    final clearFields = _value(row, 'clearFields')
        .toLowerCase()
        .split(RegExp(r'[,;|]'))
        .map((item) => item.trim())
        .toSet();

    if (clearFields.contains(clearKey)) {
      values[column] = null;
      return;
    }

    final value = _value(row, rowKey);

    if (value.isNotEmpty) {
      values[column] = value;
    } else if (existing == null) {
      values[column] = null;
    }
  }

  void _applyNumberField(
    Map<String, Object?> values,
    Map<String, Object?>? existing,
    Map<String, String> row,
    String column,
    String rowKey,
    String clearKey,
    String bookId,
  ) {
    final clearFields = _value(row, 'clearFields')
        .toLowerCase()
        .split(RegExp(r'[,;|]'))
        .map((item) => item.trim())
        .toSet();

    if (clearFields.contains(clearKey)) {
      values[column] = null;
      return;
    }

    final value = _value(row, rowKey);

    if (value.isNotEmpty) {
      final number = int.tryParse(value);

      if (number == null) {
        throw StateError(
          'Invalid number in $rowKey for $bookId: $value',
        );
      }

      values[column] = number;
    } else if (existing == null) {
      values[column] = null;
    }
  }

  String _value(Map<String, String> row, String key) {
    return (row[key] ?? '').trim();
  }
}
