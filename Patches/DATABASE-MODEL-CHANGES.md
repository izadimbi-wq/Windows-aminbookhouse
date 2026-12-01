# Required database and model changes

The repository currently uses SQLite schema version 6. The new search screen calls `advancedSearch` with `authors`, `publisher`, `publicationPlace`, `years`, and `subjects`. Apply all items below before building the APK.

## `lib/models/book.dart`
Add `this.subjects,` to the constructor and add `final String? subjects;` alongside the other bibliographic fields.

## `lib/data/catalog_database.dart`
1. Change `_databaseVersion` from 6 to 7.
2. In `_createSchema`, add `subjects TEXT,` after `summary_text TEXT,` in the `editions` table.
3. In `onUpgrade`, in the existing `else` block after the version-6 migration, add:

```dart
if (oldVersion < 7) {
  await db.execute('ALTER TABLE editions ADD COLUMN subjects TEXT');
}
```

4. In `_seedCatalog` INSERT column list add `subjects` after `summary_text`; add one placeholder; add `subjects = COALESCE(excluded.subjects, editions.subjects)` to the upsert list; append `row['subjects']` to values.
5. In `_mapBook`, add `subjects: row['subjects'] as String?,` to the `Book` constructor.
6. Replace the existing `advancedSearch` method with:

```dart
Future<List<Book>> advancedSearch({
  String title = '', String authors = '', String publisher = '',
  String publicationPlace = '', String years = '', String subjects = '',
}) async {
  final db = await database;
  final conditions = <String>[];
  final args = <Object?>[];
  void like(String column, String value) {
    final v = value.trim();
    if (v.isNotEmpty) { conditions.add('$column LIKE ?'); args.add('%$v%'); }
  }
  like('e.title', title);
  final creator = authors.trim();
  if (creator.isNotEmpty) {
    conditions.add('(e.author LIKE ? OR e.translator LIKE ? OR e.editor LIKE ?)');
    final pattern = '%$creator%';
    args.addAll([pattern, pattern, pattern]);
  }
  like('e.publisher', publisher);
  like('e.publication_place', publicationPlace);
  like('e.subjects', subjects);
  final y = years.trim();
  if (y.isNotEmpty) {
    final range = RegExp(r'^(\d{1,4})\s*-\s*(\d{1,4})$').firstMatch(y);
    if (range != null) {
      final a = int.parse(range.group(1)!); final b = int.parse(range.group(2)!);
      conditions.add('e.publication_year BETWEEN ? AND ?');
      args.addAll([a < b ? a : b, a > b ? a : b]);
    } else {
      final year = int.tryParse(y);
      if (year != null) { conditions.add('e.publication_year = ?'); args.add(year); }
      else { conditions.add('CAST(e.publication_year AS TEXT) LIKE ?'); args.add('%$y%'); }
    }
  }
  final where = conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';
  final rows = await db.rawQuery('''
    SELECT e.*, w.persian_title, l.name AS language_name
    FROM editions e JOIN works w ON w.id = e.work_id
    JOIN languages l ON l.code = e.language_code
    $where
    ORDER BY l.name COLLATE NOCASE, e.title COLLATE NOCASE, e.id
  ''', args);
  return rows.map(_mapBook).toList(growable: false);
}
```

## Subjects screen UI strings
In `lib/screens/subjects_screen.dart`, translate all interface-only strings to English: app bar title `Subjects & Hashtags`; tooltip `Show all subjects`; loading/error/empty messages; search hint `Search books in this subject or hashtag`; count `related books`; no-results message. Keep actual subject names and hashtags in their original language, because those are classification metadata, not UI controls.

## Important metadata limitation
The current `assets/data/catalog_seed.json` has no `subjects` property. This migration makes subject search possible, but existing records will not match the Subjects filter until subject metadata is added to the catalog spreadsheet/JSON feed. Do not invent subject tags.
