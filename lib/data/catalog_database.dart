import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/book.dart';
import '../services/pdf_source.dart';

/// Local catalogue database.
///
/// Language is descriptive metadata, not a prerequisite for storing a book.
/// Book IDs (catalog_id) remain the stable import identity. Existing internal
/// IDs and all existing edition values are preserved during schema migration.
class CatalogDatabase {
  CatalogDatabase._();

  static final CatalogDatabase instance = CatalogDatabase._();
  static const _databaseName = 'aminbookhouse_catalog.db';
  static const _databaseVersion = 17;

  Database? _database;
  Future<Database>? _databaseFuture;

  Future<Database> get database {
    if (_database != null) return Future.value(_database!);
    return _databaseFuture ??= _openDatabase();
  }

  Future<Database> _openDatabase() async {
    Database? openedDatabase;
    try {
      final directory = await getDatabasesPath();
      openedDatabase = await openDatabase(
        p.join(directory, _databaseName),
        version: _databaseVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _createSchema,
        onUpgrade: (db, oldVersion, newVersion) async {
          // SQLite runs onUpgrade in a transaction. Rebuilding the child
          // editions table preserves its rows and IDs while removing only
          // the language foreign-key requirement.
          if (oldVersion < 15) {
            await _migrateEditionsForFlexibleLanguages(db);
          }
          await _ensureEditionColumns(db);
          await _createIndexes(db);
        },
        onOpen: (db) async {
          await _ensureEditionColumns(db);
          await _createIndexes(db);
        },
      );
      _database = openedDatabase;
      return openedDatabase;
    } catch (_) {
      if (openedDatabase != null) await openedDatabase.close();
      _databaseFuture = null;
      rethrow;
    }
  }

  Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS languages (
        code TEXT PRIMARY KEY,
        name TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS works (
        id TEXT PRIMARY KEY,
        persian_title TEXT
      )
    ''');

    await db.execute(_editionsCreateSql('editions', includeLanguageForeignKey: false));
    await _ensureEditionColumns(db);
    await _createIndexes(db);
  }

  String _editionsCreateSql(
    String tableName, {
    required bool includeLanguageForeignKey,
  }) {
    // No foreign key to languages or works: neither metadata table may
    // prevent a bibliographic record from being stored or migrated.
    const languageForeignKey = '';
    return '''
      CREATE TABLE IF NOT EXISTS $tableName (
        id TEXT PRIMARY KEY,
        catalog_id TEXT UNIQUE,
        work_id TEXT,
        language_code TEXT,
        title TEXT NOT NULL,
        translator TEXT,
        author TEXT,
        editor TEXT,
        edition TEXT,
        printing_number TEXT,
        series TEXT,
        volume_number TEXT,
        publisher TEXT,
        publication_place TEXT,
        publication_year INTEGER,
        page_count INTEGER,
        source_page INTEGER,
        pdf_asset_path TEXT,
        text_asset_path TEXT,
        pdf_remote_id TEXT,
        cover_image_path TEXT,
        summary_text TEXT,
        subjects TEXT,
        hashtags TEXT,
        subject_categories TEXT,
        audiobook_asset_path TEXT,
        isbn TEXT,
        status TEXT,
        sync_clear_fields TEXT
        $languageForeignKey
      )
    ''';
  }


Future<void> _migrateEditionsForFlexibleLanguages(DatabaseExecutor db) async {
  final table = await db.rawQuery(
    "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'editions'",
  );

  if (table.isEmpty) {
    await db.execute(
      _editionsCreateSql(
        'editions',
        includeLanguageForeignKey: false,
      ),
    );
    return;
  }

  await _ensureEditionColumns(db);

  final info = await db.rawQuery('PRAGMA table_info(editions)');
  final oldColumns =
      info.map((row) => row['name'] as String).toSet();

  const columns = <String>[
    'id',
    'catalog_id',
    'work_id',
    'language_code',
    'title',
    'translator',
    'author',
    'editor',
    'publisher',
    'publication_place',
    'publication_year',
    'page_count',
    'source_page',
    'pdf_asset_path',
    'text_asset_path',
    'pdf_remote_id',
    'cover_image_path',
    'summary_text',
    'subjects',
    'hashtags',
    'subject_categories',
    'audiobook_asset_path',
    'isbn',
    'status',
    'sync_clear_fields',
  ];

  final copyColumns =
      columns.where(oldColumns.contains).toList();

  await db.execute('DROP TABLE IF EXISTS editions_new');

  await db.execute(
    _editionsCreateSql(
      'editions_new',
      includeLanguageForeignKey: false,
    ),
  );

  final names =
      copyColumns.map((column) => '"$column"').join(', ');

  await db.execute(
    'INSERT INTO editions_new ($names) SELECT $names FROM editions',
  );

  await db.execute('DROP TABLE editions');

  await db.execute(
    'ALTER TABLE editions_new RENAME TO editions',
  );
}


  Future<void> _ensureEditionColumns(DatabaseExecutor db) async {
    final table = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'editions'",
    );
    if (table.isEmpty) return;

    final info = await db.rawQuery('PRAGMA table_info(editions)');
    final existing = info.map((row) => row['name'] as String).toSet();
    const columns = <String, String>{
      'catalog_id': 'TEXT',
      'language_code': 'TEXT',
      'translator': 'TEXT',
      'author': 'TEXT',
      'editor': 'TEXT',
      'edition': 'TEXT',
      'printing_number': 'TEXT',
      'series': 'TEXT',
      'volume_number': 'TEXT',
      'publisher': 'TEXT',
      'publication_place': 'TEXT',
      'publication_year': 'INTEGER',
      'page_count': 'INTEGER',
      'source_page': 'INTEGER',
      'pdf_asset_path': 'TEXT',
      'text_asset_path': 'TEXT',
      'pdf_remote_id': 'TEXT',
      'cover_image_path': 'TEXT',
      'summary_text': 'TEXT',
      'subjects': 'TEXT',
      'hashtags': 'TEXT',
      'subject_categories': 'TEXT',
      'audiobook_asset_path': 'TEXT',
      'isbn': 'TEXT',
      'status': 'TEXT',
      'sync_clear_fields': 'TEXT',
    };

    for (final entry in columns.entries) {
      if (existing.contains(entry.key)) continue;
      await db.execute(
        'ALTER TABLE editions ADD COLUMN ${entry.key} ${entry.value}',
      );
    }
  }

  Future<void> _createIndexes(DatabaseExecutor db) async {
    await db.execute('CREATE INDEX IF NOT EXISTS editions_work_idx ON editions(work_id)');
    await db.execute('CREATE INDEX IF NOT EXISTS editions_language_idx ON editions(language_code)');
    await db.execute('CREATE INDEX IF NOT EXISTS editions_title_idx ON editions(title)');
    await db.execute('CREATE INDEX IF NOT EXISTS editions_id_idx ON editions(id)');
    await db.execute('CREATE INDEX IF NOT EXISTS editions_publisher_idx ON editions(publisher)');
    await db.execute('CREATE INDEX IF NOT EXISTS editions_author_idx ON editions(author)');
    await db.execute('CREATE UNIQUE INDEX IF NOT EXISTS editions_catalog_id_idx ON editions(catalog_id)');
  }

  Future<List<Book>> getBooks({
    String query = '',
    String? languageCode,
    String? publicationPlace,
  }) async {
    final db = await database;
    final conditions = <String>[];
    final args = <Object?>[];

    if (query.trim().isNotEmpty) {
      final pattern = '%${query.trim()}%';
      conditions.add('''
        (e.catalog_id LIKE ? OR e.title LIKE ? OR
         w.persian_title LIKE ? OR e.author LIKE ? OR e.translator LIKE ? OR
         e.editor LIKE ? OR e.edition LIKE ? OR e.printing_number LIKE ? OR
         e.series LIKE ? OR e.volume_number LIKE ? OR e.publisher LIKE ? OR e.publication_place LIKE ? OR
         e.subjects LIKE ? OR e.subject_categories LIKE ? OR
e.hashtags LIKE ? OR l.name LIKE ? OR
         e.language_code LIKE ? OR CAST(e.publication_year AS TEXT) LIKE ?)
      ''');
      args.addAll(List<Object?>.filled(18, pattern));
    }
    if (languageCode != null && languageCode.isNotEmpty) {
      conditions.add('e.language_code = ?');
      args.add(languageCode);
    }
    if (publicationPlace != null && publicationPlace.isNotEmpty) {
      conditions.add('e.publication_place = ?');
      args.add(publicationPlace);
    }

    final where = conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';
    final rows = await db.rawQuery('''
      SELECT e.*, w.persian_title, l.name AS language_name
      FROM editions e
      LEFT JOIN works w ON w.id = e.work_id
      LEFT JOIN languages l ON l.code = e.language_code
      $where
      ORDER BY COALESCE(l.name, e.language_code, '') COLLATE NOCASE,
               e.title COLLATE NOCASE, e.id
    ''', args);
    return rows.map(_mapBook).toList(growable: false);
  }

  Future<List<Book>> advancedSearch({
    String title = '',
    String authors = '',
    String publisher = '',
    String publicationPlace = '',
    String years = '',
    String keywords = '',
    String subjects = '',
    String subjectCategories = '',
  }) async {
    final db = await database;
    final conditions = <String>[];
    final args = <Object?>[];

    void addCondition(String column, String value, {String? alternateColumn}) {
      final normalized = value.trim();
      if (normalized.isEmpty) return;
      if (alternateColumn == null) {
        conditions.add('$column LIKE ?');
        args.add('%$normalized%');
      } else {
        conditions.add('($column LIKE ? OR $alternateColumn LIKE ?)');
        args.addAll(['%$normalized%', '%$normalized%']);
      }
    }

    addCondition('e.title', title, alternateColumn: 'w.persian_title');
    final creator = authors.trim();
    if (creator.isNotEmpty) {
      conditions.add('(e.author LIKE ? OR e.translator LIKE ? OR e.editor LIKE ?)');
      final pattern = '%$creator%';
      args.addAll([pattern, pattern, pattern]);
    }
    addCondition('e.publisher', publisher);
    addCondition('e.publication_place', publicationPlace);
    addCondition('e.subject_categories', subjectCategories);
    addCondition('e.subjects', subjects);
    addCondition('e.hashtags', keywords);

    final yearQuery = years.trim();
    if (yearQuery.isNotEmpty) {
      final range = RegExp(r'^(\d{1,4})\s*-\s*(\d{1,4})$').firstMatch(yearQuery);
      if (range != null) {
        final first = int.parse(range.group(1)!);
        final second = int.parse(range.group(2)!);
        conditions.add('e.publication_year BETWEEN ? AND ?');
        args.addAll([first < second ? first : second, first > second ? first : second]);
      } else {
        final year = int.tryParse(yearQuery);
        if (year != null) {
          conditions.add('e.publication_year = ?');
          args.add(year);
        } else {
          conditions.add('CAST(e.publication_year AS TEXT) LIKE ?');
          args.add('%$yearQuery%');
        }
      }
    }

    final where = conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';
    final rows = await db.rawQuery('''
      SELECT e.*, w.persian_title, l.name AS language_name
      FROM editions e
      LEFT JOIN works w ON w.id = e.work_id
      LEFT JOIN languages l ON l.code = e.language_code
      $where
      ORDER BY COALESCE(l.name, e.language_code, '') COLLATE NOCASE,
               e.title COLLATE NOCASE, e.id
    ''', args);
    return rows.map(_mapBook).toList(growable: false);
  }

  Future<List<Map<String, Object?>>> getPublicationPlaces() async {
    final db = await database;
    return db.rawQuery('''
      SELECT publication_place AS place,
             COUNT(id) AS edition_count,
             COUNT(DISTINCT language_code) AS language_count
      FROM editions
      WHERE publication_place IS NOT NULL AND TRIM(publication_place) <> ''
      GROUP BY publication_place
      ORDER BY publication_place COLLATE NOCASE
    ''');
  }

  Future<void> updateBookSummary(String bookId, String? summary) async {
    final db = await database;
    await db.update(
      'editions',
      {'summary_text': summary?.trim().isEmpty == true ? null : summary?.trim()},
      where: 'catalog_id = ?',
      whereArgs: [bookId],
    );
  }

  Future<Book?> getBook(String bookId) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT e.*, w.persian_title, l.name AS language_name
      FROM editions e
      LEFT JOIN works w ON w.id = e.work_id
      LEFT JOIN languages l ON l.code = e.language_code
      WHERE e.catalog_id = ? LIMIT 1
    ''', [bookId]);
    return rows.isEmpty ? null : _mapBook(rows.first);
  }

  Future<List<Map<String, String>>> getLanguages() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT l.code, l.name, COUNT(e.id) AS edition_count
      FROM languages l
      LEFT JOIN editions e ON e.language_code = l.code
      GROUP BY l.code, l.name
      ORDER BY l.name COLLATE NOCASE
    ''');
    return rows.map((row) => {
      'code': row['code'] as String,
      'name': row['name'] as String,
      'count': '${row['edition_count']}',
    }).toList(growable: false);
  }

  Book _mapBook(Map<String, Object?> row) {
    final assetPath = row['pdf_asset_path'] as String?;
    final remoteId = row['pdf_remote_id'] as String?;
    final languageName = row['language_name'] as String?;
    final languageCode = row['language_code'] as String?;
    return Book(
      id: row['id'] as String,
      catalogId: row['catalog_id'] as String?,
      title: row['title'] as String,
      originalTitle: row['persian_title'] as String?,
      persianTitle: row['persian_title'] as String?,
      language: languageName ?? languageCode,
      languageCode: languageCode,
      translator: row['translator'] as String?,
      author: row['author'] as String?,
      editor: row['editor'] as String?,
      edition: row['edition'] as String?,
      printingNumber: row['printing_number'] as String?,
      series: row['series'] as String?,
      volumeNumber: row['volume_number'] as String?,
      publisher: row['publisher'] as String?,
      isbn: row['isbn'] as String?,
      publicationPlace: row['publication_place'] as String?,
      publicationYear: row['publication_year'] as int?,
      pageCount: row['page_count'] as int?,
      sourcePage: row['source_page'] as int?,
      coverImagePath: row['cover_image_path'] as String?,
      summaryText: row['summary_text'] as String?,
      subjects: row['subjects'] as String?,
      subjectCategories: row['subject_categories'] as String?,
      hashtags: row['hashtags'] as String?,
      status: row['status'] as String?,
      audiobookAssetPath: row['audiobook_asset_path'] as String?,
      textAssetPath: row['text_asset_path'] as String?,
      pdfSource: assetPath != null
          ? AssetPdfSource(assetPath)
          : remoteId != null
              ? RemotePdfSource(remoteId)
              : null,
    );
  }
}
