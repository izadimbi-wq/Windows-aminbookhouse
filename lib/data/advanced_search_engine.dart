
import 'catalog_database.dart';
import '../models/book.dart';
import '../models/advanced_search_query.dart';
import '../services/pdf_source.dart';

class AdvancedSearchEngine {
  AdvancedSearchEngine._();

  static Future<List<Book>> search(
    AdvancedSearchQuery query,
  ) async {
    if (!query.isValid) {
      throw ArgumentError('عبارت جستجو معتبر نیست.');
    }

    final db = await CatalogDatabase.instance.database;
    final args = <Object?>[];

    String column(SearchField field) {
      switch (field) {
        case SearchField.title:
          return 'e.title';
        case SearchField.persianTitle:
          return 'w.persian_title';
        case SearchField.catalogId:
          return 'e.catalog_id';
        case SearchField.author:
          return 'e.author';
        case SearchField.translator:
          return 'e.translator';
        case SearchField.editor:
          return 'e.editor';
        case SearchField.publisher:
          return 'e.publisher';
        case SearchField.publicationPlace:
          return 'e.publication_place';
        case SearchField.publicationYear:
          return 'e.publication_year';
        case SearchField.language:
          return 'l.name';
        case SearchField.languageCode:
          return 'e.language_code';
        case SearchField.subjects:
          return 'e.subjects';
        case SearchField.keywords:
          return 'e.hashtags';
        case SearchField.textAttachment:
          return 'e.text_asset_path';
        case SearchField.audioAttachment:
          return 'e.audiobook_asset_path';
      }
    }

    String compileCondition(SearchCondition condition) {
      if (!condition.isValid) {
        throw ArgumentError('شرط جستجو معتبر نیست.');
      }

      final col = column(condition.field);
      final value = condition.value.trim();

      if (condition.operator == SearchOperator.isEmpty) {
        return "($col IS NULL OR TRIM(CAST($col AS TEXT)) = '')";
      }

      if (condition.operator == SearchOperator.isNotEmpty) {
        return "($col IS NOT NULL AND TRIM(CAST($col AS TEXT)) <> '')";
      }

      if (value.isEmpty) {
        throw ArgumentError('مقدار جستجو خالی است.');
      }

      switch (condition.operator) {
        case SearchOperator.contains:
          args.add(value);
          return "instr(lower(coalesce(CAST($col AS TEXT), '')), lower(?)) > 0";

        case SearchOperator.doesNotContain:
          args.add(value);
          return "instr(lower(coalesce(CAST($col AS TEXT), '')), lower(?)) = 0";

        case SearchOperator.equals:
          args.add(value);
          return "lower(trim(CAST($col AS TEXT))) = lower(?)";

        case SearchOperator.startsWith:
          args.addAll([value, value]);
          return "lower(substr(coalesce(CAST($col AS TEXT), ''), 1, length(?))) = lower(?)";

        case SearchOperator.endsWith:
          args.addAll([value, value]);
          return "lower(substr(coalesce(CAST($col AS TEXT), ''), -length(?))) = lower(?)";

        case SearchOperator.greaterThan:
        case SearchOperator.greaterThanOrEqual:
        case SearchOperator.lessThan:
        case SearchOperator.lessThanOrEqual:
        case SearchOperator.between:
          if (condition.field != SearchField.publicationYear) {
            throw ArgumentError('عملگر عددی فقط برای سال انتشار مجاز است.');
          }

          final first = int.tryParse(value);

          if (first == null) {
            throw ArgumentError('سال انتشار معتبر نیست.');
          }

          if (condition.operator == SearchOperator.between) {
            final second = int.tryParse(
              condition.secondValue?.trim() ?? '',
            );

            if (second == null) {
              throw ArgumentError('سال دوم معتبر نیست.');
            }

            args.addAll([
              first < second ? first : second,
              first > second ? first : second,
            ]);

            return '$col BETWEEN ? AND ?';
          }

          args.add(first);

          switch (condition.operator) {
            case SearchOperator.greaterThan:
              return '$col > ?';
            case SearchOperator.greaterThanOrEqual:
              return '$col >= ?';
            case SearchOperator.lessThan:
              return '$col < ?';
            case SearchOperator.lessThanOrEqual:
              return '$col <= ?';
            default:
              throw ArgumentError('عملگر عددی نامعتبر است.');
          }

        case SearchOperator.isEmpty:
        case SearchOperator.isNotEmpty:
          break;
      }

      throw ArgumentError('عملگر جستجو پشتیبانی نمی‌شود.');
    }

    String compileExpression(SearchExpression expression) {
      if (expression is SearchCondition) {
        return compileCondition(expression);
      }

      if (expression is SearchGroup) {
        if (expression.expressions.isEmpty) {
          throw ArgumentError('گروه جستجو خالی است.');
        }

        final parts = expression.expressions
            .map(compileExpression)
            .toList(growable: false);

        final operator =
            expression.operator == BooleanOperator.and
                ? ' AND '
                : ' OR ';

        var result = '(${parts.join(operator)})';

        if (expression.negated) {
          result = 'NOT $result';
        }

        return result;
      }

      throw ArgumentError('ساختار عبارت جستجو ناشناخته است.');
    }

    final where = compileExpression(query.root);

    final rows = await db.rawQuery('''
      SELECT e.*, w.persian_title, l.name AS language_name
      FROM editions e
      JOIN works w ON w.id = e.work_id
      JOIN languages l ON l.code = e.language_code
      WHERE $where
      ORDER BY
        l.name COLLATE NOCASE,
        e.title COLLATE NOCASE,
        e.id
    ''', args);

    return rows.map(_mapBook).toList(growable: false);
  }

  static Book _mapBook(Map<String, Object?> row) {
    final assetPath = row['pdf_asset_path'] as String?;
    final remoteId = row['pdf_remote_id'] as String?;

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
      coverImagePath: row['cover_image_path'] as String?,
      summaryText: row['summary_text'] as String?,
      subjects: row['subjects'] as String?,
      hashtags: row['hashtags'] as String?,
      textAssetPath: row['text_asset_path'] as String?,
      audiobookAssetPath: row['audiobook_asset_path'] as String?,
      pdfSource: assetPath != null
          ? AssetPdfSource(assetPath)
          : remoteId != null
              ? RemotePdfSource(remoteId)
              : null,
    );
  }
}
