import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/book.dart';
import '../services/pdf_source.dart';

class CatalogDatabase {
  CatalogDatabase._();

  static final CatalogDatabase instance = CatalogDatabase._();
  static const _databaseName = 'aminbookhouse_catalog.db';
  static const _databaseVersion = 14;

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
          await _createSchema(db, newVersion);
        },
        // Repair missing columns in databases that were already created.
        // This does not renumber or replace either ID.
        onOpen: (db) async {
          await _ensureEditionColumns(db);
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

    await db.execute('''
      CREATE TABLE IF NOT EXISTS editions (
        id TEXT PRIMARY KEY,
        catalog_id TEXT UNIQUE,
        work_id TEXT NOT NULL,
        language_code TEXT NOT NULL,
        title TEXT NOT NULL,
        translator TEXT,
        author TEXT,
        editor TEXT,
        publisher TEXT,
        publication_place TEXT,
        publication_year INTEGER,
        page_count INTEGER,
        source_page INTEGER,
        pdf_asset_path TEXT,
        pdf_remote_id TEXT,
        cover_image_path TEXT,
        summary_text TEXT,
        subjects TEXT,
        hashtags TEXT,
        audiobook_asset_path TEXT,
        FOREIGN KEY(work_id) REFERENCES works(id),
        FOREIGN KEY(language_code) REFERENCES languages(code)
      )
    ''');

    await _ensureEditionColumns(db);

    await db.execute(
      'CREATE INDEX IF NOT EXISTS editions_work_idx ON editions(work_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS editions_language_idx ON editions(language_code)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS editions_title_idx ON editions(title)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS editions_id_idx ON editions(id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS editions_publisher_idx ON editions(publisher)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS editions_author_idx ON editions(author)',
    );
    await db.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS editions_catalog_id_idx ON editions(catalog_id)',
    );
  }
  Future<void> _ensureEditionColumns(DatabaseExecutor db) async {
    final info = await db.rawQuery('PRAGMA table_info(editions)');
    final existing = info.map((row) => row['name'] as String).toSet();
    const columns = <String, String>{
      'catalog_id': 'TEXT',
      'cover_image_path': 'TEXT',
      'summary_text': 'TEXT',
      'author': 'TEXT',
      'editor': 'TEXT',
      'subjects': 'TEXT',
      'hashtags': 'TEXT',
      'audiobook_asset_path': 'TEXT',
    };

    for (final entry in columns.entries) {
      if (existing.contains(entry.key)) continue;
      await db.execute(
        'ALTER TABLE editions ADD COLUMN ${entry.key} ${entry.value}',
      );
    }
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
        (
          e.catalog_id LIKE ? OR e.title LIKE ? OR
          w.persian_title LIKE ? OR e.author LIKE ? OR e.translator LIKE ? OR
          e.editor LIKE ? OR e.publisher LIKE ? OR e.publication_place LIKE ? OR
          e.subjects LIKE ? OR e.hashtags LIKE ? OR l.name LIKE ? OR
          e.language_code LIKE ? OR
          CAST(e.publication_year AS TEXT) LIKE ?
        )
      ''');
      args.addAll(List<Object?>.filled(13, pattern));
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
      JOIN works w ON w.id = e.work_id
      JOIN languages l ON l.code = e.language_code
      $where
      ORDER BY l.name COLLATE NOCASE, e.title COLLATE NOCASE, e.id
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
    
  }) async {
    final db = await database;
    final conditions = <String>[];
    final args = <Object?>[];

    void addCondition(
      String column,
      String value, {
      String? alternateColumn,
    }) {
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
    addCondition('e.subjects', subjects); 
    addCondition('e.hashtags', keywords);

    final yearQuery = years.trim();
    if (yearQuery.isNotEmpty) {
      final range = RegExp(r'^(\d{1,4})\s*-\s*(\d{1,4})$').firstMatch(yearQuery);
      if (range != null) {
        final first = int.parse(range.group(1)!);
        final second = int.parse(range.group(2)!);
        conditions.add('e.publication_year BETWEEN ? AND ?');
        args.addAll([
          first < second ? first : second,
          first > second ? first : second,
        ]);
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
      JOIN works w ON w.id = e.work_id
      JOIN languages l ON l.code = e.language_code
      $where
      ORDER BY l.name COLLATE NOCASE, e.title COLLATE NOCASE, e.id
    ''', args);

    return rows.map(_mapBook).toList(growable: false);
  }

  Future<List<Map<String, Object?>>> getPublicationPlaces() async {
    final db = await database;
    return db.rawQuery('''
      SELECT e.publication_place AS place,
             COUNT(e.id) AS edition_count,
             COUNT(DISTINCT e.language_code) AS language_count
      FROM editions e
      WHERE e.publication_place IS NOT NULL
        AND TRIM(e.publication_place) <> ''
      GROUP BY e.publication_place
      ORDER BY e.publication_place COLLATE NOCASE
    ''');
  }

  Future<void> updateBookSummary(String bookId, String? summary) async {
    final db = await database;
    await db.update(
      'editions',
      {
        'summary_text':
            summary?.trim().isEmpty == true ? null : summary?.trim(),
      },
      where: 'catalog_id = ?',
      whereArgs: [bookId],
    );
  }

  Future<Book?> getBook(String bookId) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT e.*, w.persian_title, l.name AS language_name
      FROM editions e
      JOIN works w ON w.id = e.work_id
      JOIN languages l ON l.code = e.language_code
      WHERE e.catalog_id = ?
      LIMIT 1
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

    return rows
        .map((row) => {
              'code': row['code'] as String,
              'name': row['name'] as String,
              'count': '${row['edition_count']}',
            })
        .toList(growable: false);
  }

  Book _mapBook(Map<String, Object?> row) {
    final assetPath = row['pdf_asset_path'] as String?;
    final remoteId = row['pdf_remote_id'] as String?;
    final coverImagePath = row['cover_image_path'] as String?;

    return Book(
      id: row['id'] as String,
      catalogId: row['catalog_id'] as String?,
      title: row['title'] as String,
      originalTitle: row['persian_title'] as String?,
      persianTitle: row['persian_title'] as String?,
      language: row['language_name'] as String?,
      languageCode: row['language_code'] as String?,
      translator: row['translator'] as String?,
      author: row['author'] as String?,
      editor: row['editor'] as String?,
      publisher: row['publisher'] as String?,
      publicationPlace: row['publication_place'] as String?,
      publicationYear: row['publication_year'] as int?,
      pageCount: row['page_count'] as int?,
      sourcePage: row['source_page'] as int?,
      coverImagePath: coverImagePath,
      summaryText: row['summary_text'] as String?,
      subjects: row['subjects'] as String?,
      hashtags: row['hashtags'] as String?,
      audiobookAssetPath: row['audiobook_asset_path'] as String?,
      pdfSource: assetPath != null
          ? AssetPdfSource(assetPath)
          : remoteId != null
              ? RemotePdfSource(remoteId)
              : null,
    );
  }
}