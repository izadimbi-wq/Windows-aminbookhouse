
import '../models/book.dart';

class SubjectCategory {
  const SubjectCategory({
    required this.id,
    required this.title,
  });

  final String id;
  final String title;
}

class SubjectDefinition {
  const SubjectDefinition({
    required this.id,
    required this.categoryId,
    required this.categoryTitle,
    required this.title,
    required this.tags,
    required this.keywords,
  });

  final String id;
  final String categoryId;
  final String categoryTitle;
  final String title;
  final List<String> tags;
  final List<String> keywords;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SubjectDefinition && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

class SubjectIndex {
  const SubjectIndex({
    required this.categories,
    required this.subjectsByCategory,
  });

  final List<SubjectCategory> categories;
  final Map<String, Map<SubjectDefinition, List<Book>>>
      subjectsByCategory;

  List<SubjectDefinition> get allSubjects {
    return subjectsByCategory.values
        .expand((group) => group.keys)
        .toList();
  }

  List<String> get allHashtags {
    final result = <String>{};

    for (final subjects in subjectsByCategory.values) {
      for (final subject in subjects.keys) {
        result.addAll(subject.tags);
      }
    }

    return result.toList()..sort();
  }

  List<Book> booksForSubject(String subjectId) {
    for (final subjects in subjectsByCategory.values) {
      for (final entry in subjects.entries) {
        if (entry.key.id == subjectId) {
          return entry.value;
        }
      }
    }

    return const [];
  }

  List<Book> booksForHashtag(String hashtag) {
    final normalized = _normalize(
      hashtag.replaceAll(RegExp(r'^#+'), ''),
    );

    final result = <Book>[];
    final seen = <String>{};

    for (final subjects in subjectsByCategory.values) {
      for (final entry in subjects.entries) {
        final matches = entry.key.tags.any(
          (tag) => _normalize(
            tag.replaceAll(RegExp(r'^#+'), '').replaceAll('_', ' '),
          ) == normalized.replaceAll('_', ' '),
        );

        if (!matches) continue;

        for (final book in entry.value) {
          if (seen.add(book.id)) {
            result.add(book);
          }
        }
      }
    }

    return result;
  }
}

class _SubjectRule {
  const _SubjectRule({
    required this.categoryId,
    required this.title,
    required this.keywords,
  });

  final String categoryId;
  final String title;
  final List<String> keywords;
}

const List<SubjectCategory> subjectCategories = [
  SubjectCategory(id: 'religion', title: 'Religion'),
  SubjectCategory(id: 'history', title: 'History'),
  SubjectCategory(id: 'politics', title: 'Politics'),
  SubjectCategory(id: 'society', title: 'Society'),
  SubjectCategory(id: 'culture', title: 'Culture'),
  SubjectCategory(id: 'education', title: 'Education'),
  SubjectCategory(id: 'other', title: 'Other'),
];

String _normalize(String value) {
  return value
      .trim()
      .replaceAll('ي', 'ی')
      .replaceAll('ك', 'ک')
      .replaceAll(RegExp(r'\s+'), ' ')
      .toLowerCase();
}

String _cleanIndexValue(String value) {
  return value
      .replaceAll(RegExp(r'^#+'), '')
      .replaceAll('_', ' ')
      .trim();
}

List<String> _splitSubjects(String? raw) {
  if (raw == null || raw.trim().isEmpty) {
    return const [];
  }

  final result = <String>[];
  final seen = <String>{};

  for (final part in raw.split(RegExp(r'[,،;؛|\n]+'))) {
    final value = _cleanIndexValue(part);
    final key = _normalize(value);

    if (value.isNotEmpty && seen.add(key)) {
      result.add(value);
    }
  }

  return result;
}

List<String> _splitHashtags(String? raw) {
  if (raw == null || raw.trim().isEmpty) {
    return const [];
  }

  final result = <String>[];
  final seen = <String>{};

  for (final part in raw.split(RegExp(r'[\s,،;؛|\n]+'))) {
    final value = _cleanIndexValue(part);

    if (value.isEmpty) continue;

    final normalized = _normalize(value);
    final tag = '#${normalized.replaceAll(' ', '_')}';

    if (seen.add(normalized)) {
      result.add(tag);
    }
  }

  return result;
}

final List<_SubjectRule> _rules = [
  _SubjectRule(
    categoryId: 'religion',
    title: 'Religion',
    keywords: ['religion', 'islam', 'دین', 'اسلام'],
  ),
  _SubjectRule(
    categoryId: 'history',
    title: 'History',
    keywords: ['history', 'تاریخ'],
  ),
  _SubjectRule(
    categoryId: 'politics',
    title: 'Politics',
    keywords: ['politics', 'سیاست'],
  ),
  _SubjectRule(
    categoryId: 'society',
    title: 'Society',
    keywords: ['society', 'جامعه'],
  ),
  _SubjectRule(
    categoryId: 'culture',
    title: 'Culture',
    keywords: ['culture', 'فرهنگ'],
  ),
  _SubjectRule(
    categoryId: 'education',
    title: 'Education',
    keywords: ['education', 'آموزش'],
  ),
];

_SubjectRule? _categoryForSubject(String subject) {
  final normalized = _normalize(subject);

  for (final rule in _rules) {
    if (_normalize(rule.title) == normalized ||
        rule.keywords.any(
          (keyword) => _normalize(keyword) == normalized,
        )) {
      return rule;
    }
  }

  return null;
}

String _makeTag(String value) {
  return '#${_normalize(value).replaceAll(' ', '_')}';
}

/// Builds the subject and keyword index exclusively from Excel fields.
///
/// Subjects are read only from book.subjects.
/// Keywords are read only from book.hashtags.
/// Book titles are never used to infer subjects.
SubjectIndex classifyBooks(List<Book> books) {
  final grouped =
      <String, Map<SubjectDefinition, List<Book>>>{};

  void addBook({
    required Book book,
    required String categoryId,
    required String title,
    required String idPrefix,
    required List<String> tags,
    required List<String> keywords,
  }) {
    final category = subjectCategories.firstWhere(
      (item) => item.id == categoryId,
      orElse: () => subjectCategories.last,
    );

    final normalizedTitle = _normalize(title);

    if (normalizedTitle.isEmpty) return;

    final definition = SubjectDefinition(
      id: '$idPrefix:$categoryId:$normalizedTitle',
      categoryId: categoryId,
      categoryTitle: category.title,
      title: title,
      tags: List.unmodifiable(tags.toSet()),
      keywords: List.unmodifiable(keywords.toSet()),
    );

    final categorySubjects = grouped.putIfAbsent(
      categoryId,
      () => <SubjectDefinition, List<Book>>{},
    );

    final subjectBooks = categorySubjects.putIfAbsent(
      definition,
      () => <Book>[],
    );

    if (!subjectBooks.any((item) => item.id == book.id)) {
      subjectBooks.add(book);
    }
  }

  for (final book in books) {
    final explicitSubjects = _splitSubjects(book.subjects);
    final explicitKeywords = _splitHashtags(book.hashtags);

    // Subjects from Excel: each subject is indexed independently.
    for (final subjectTitle in explicitSubjects) {
      final matchedRule = _categoryForSubject(subjectTitle);

      final categoryId = matchedRule?.categoryId ?? 'other';
      final displayTitle = matchedRule?.title ?? subjectTitle;

      addBook(
        book: book,
        categoryId: categoryId,
        title: displayTitle,
        idPrefix: 'subject',
        tags: [_makeTag(subjectTitle)],
        keywords: [subjectTitle],
      );
    }

    // Keywords from Excel: always indexed independently,
    // whether or not the book has any subjects.
    for (final keywordTag in explicitKeywords) {
      final keywordTitle = keywordTag
          .replaceFirst(RegExp(r'^#+'), '')
          .replaceAll('_', ' ');

      addBook(
        book: book,
        categoryId: 'other',
        title: keywordTitle,
        idPrefix: 'keyword',
        tags: [keywordTag],
        keywords: [keywordTitle],
      );
    }
  }

  final orderedCategories =
      <String, Map<SubjectDefinition, List<Book>>>{};

  for (final category in subjectCategories) {
    final categorySubjects = grouped[category.id];

    if (categorySubjects == null || categorySubjects.isEmpty) {
      continue;
    }

    final sortedEntries = categorySubjects.entries.toList()
      ..sort((a, b) => a.key.title.compareTo(b.key.title));

    orderedCategories[category.id] = {
      for (final entry in sortedEntries)
        entry.key: List<Book>.unmodifiable(entry.value),
    };
  }

  return SubjectIndex(
    categories: subjectCategories,
    subjectsByCategory: orderedCategories,
  );
}
