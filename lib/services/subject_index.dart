import '../models/book.dart';

class SubjectCategory {
  const SubjectCategory({required this.id, required this.title, this.description = '', this.parentId});
  final String id;
  final String title;
  final String description;
  final String? parentId;
}

class SubjectDefinition {
  const SubjectDefinition({required this.id, required this.categoryId, required this.categoryTitle, required this.title, required this.tags, required this.keywords});
  final String id;
  final String categoryId;
  final String categoryTitle;
  final String title;
  final List<String> tags;
  final List<String> keywords;
  @override
  bool operator ==(Object other) => identical(this, other) || other is SubjectDefinition && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

class SubjectIndex {
  const SubjectIndex({required this.categories, required this.subjectsByCategory});
  final List<SubjectCategory> categories;
  final Map<String, Map<SubjectDefinition, List<Book>>> subjectsByCategory;
  List<SubjectDefinition> get allSubjects => subjectsByCategory.values.expand((group) => group.keys).toList();
  List<String> get allHashtags {
    final result = <String>{};
    for (final group in subjectsByCategory.values) {
      for (final subject in group.keys) { result.addAll(subject.tags); }
    }
    return result.toList()..sort();
  }
  List<Book> booksForSubject(String id) {
    for (final group in subjectsByCategory.values) {
      for (final entry in group.entries) { if (entry.key.id == id) return entry.value; }
    }
    return const [];
  }
  List<Book> booksForHashtag(String hashtag) {
    final wanted = _normalize(hashtag.replaceAll(RegExp(r'^#+'), '').replaceAll('_', ' '));
    final result = <Book>[];
    final seen = <String>{};
    for (final group in subjectsByCategory.values) {
      for (final entry in group.entries) {
        final matches = entry.key.tags.any((tag) => _normalize(tag.replaceAll(RegExp(r'^#+'), '').replaceAll('_', ' ')) == wanted);
        if (!matches) continue;
        for (final book in entry.value) { if (seen.add(book.id)) result.add(book); }
      }
    }
    return result;
  }
}

String _normalize(String value) => value.trim()
    .replaceAll('ي', 'ی').replaceAll('ك', 'ک').replaceAll('ۀ', 'ه').replaceAll('ة', 'ه')
    .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
    .replaceAll(RegExp(r'[\u200c\u200f\u202a-\u202e]'), ' ')
    .replaceAll(RegExp(r'[_-]+'), ' ')
    .replaceAll(RegExp(r'[.,:!?(){}"«»،؛؟]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

String _clean(String value) => value.replaceAll(RegExp(r'^#+'), '').trim();

List<String> _splitSubjects(String? raw) {
  if (raw == null || raw.trim().isEmpty) return const [];
  final result = <String>[];
  final seen = <String>{};
  for (final part in raw.split(RegExp(r'[,،;؛|\n\r]+'))) {
    final value = _clean(part);
    if (value.isNotEmpty && seen.add(_normalize(value))) result.add(value);
  }
  return result;
}

// SubjectCategory is the sole source of categories. '/' separates independent
// categories; '>' expresses a parent/child path.
List<String> _splitCategoryLabels(String? raw) {
  if (raw == null || raw.trim().isEmpty) return const [];
  final result = <String>[];
  final seen = <String>{};
  for (final part in raw.split('/')) {
    final value = _clean(part);
    if (value.isNotEmpty && seen.add(_normalize(value))) result.add(value);
  }
  return result;
}

String _categoryId(String label) => 'excel:${_normalize(label).replaceAll(' ', '_')}';

String _ensureCategoryPath(String rawPath, Map<String, SubjectCategory> categoriesById) {
  final parts = rawPath.split('>').map(_clean).where((part) => part.isNotEmpty).toList(growable: false);
  if (parts.isEmpty) return '';
  var parentId = _categoryId(parts.first);
  categoriesById.putIfAbsent(parentId, () => SubjectCategory(id: parentId, title: parts.first, description: 'Imported from Excel'));
  for (var i = 1; i < parts.length; i++) {
    final label = parts[i];
    final id = '$parentId::${_normalize(label).replaceAll(' ', '_')}';
    categoriesById.putIfAbsent(id, () => SubjectCategory(id: id, title: label, description: 'Imported from Excel', parentId: parentId));
    parentId = id;
  }
  return parentId;
}

String _makeTag(String value) => '#${_normalize(value).replaceAll(' ', '_')}';

SubjectIndex classifyBooks(List<Book> books) {
  final categoriesById = <String, SubjectCategory>{};
  final categoryIdsByBook = <String, List<String>>{};
  // Preserve first-seen Excel order. Never infer categories from Subjects or
  // use a built-in taxonomy.
  for (final book in books) {
    final ids = <String>[];
    for (final path in _splitCategoryLabels(book.subjectCategories)) {
      final id = _ensureCategoryPath(path, categoriesById);
      if (id.isNotEmpty && !ids.contains(id)) ids.add(id);
    }
    categoryIdsByBook[book.id] = ids;
  }

  final grouped = <String, Map<SubjectDefinition, List<Book>>>{};
  for (final book in books) {
    final categoryIds = categoryIdsByBook[book.id] ?? const <String>[];
    if (categoryIds.isEmpty) continue;
    for (final value in _splitSubjects(book.subjects)) {
      for (final categoryId in categoryIds) {
        final category = categoriesById[categoryId]!;
        final definition = SubjectDefinition(
          id: 'subject:$categoryId:${_normalize(value)}',
          categoryId: categoryId, categoryTitle: category.title, title: value,
          tags: List.unmodifiable([_makeTag(value)]), keywords: List.unmodifiable([value]),
        );
        final group = grouped.putIfAbsent(categoryId, () => <SubjectDefinition, List<Book>>{});
        final related = group.putIfAbsent(definition, () => <Book>[]);
        if (!related.any((item) => item.id == book.id)) related.add(book);
      }
    }
  }

  final ordered = <String, Map<SubjectDefinition, List<Book>>>{};
  for (final category in categoriesById.values) {
    final group = grouped[category.id];
    if (group == null || group.isEmpty) continue;
    final entries = group.entries.toList()..sort((a, b) => a.key.title.compareTo(b.key.title));
    ordered[category.id] = {for (final entry in entries) entry.key: List<Book>.unmodifiable(entry.value)};
  }
  return SubjectIndex(categories: List<SubjectCategory>.unmodifiable(categoriesById.values), subjectsByCategory: ordered);
}
