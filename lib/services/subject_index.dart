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
    final normalized = _normalize(hashtag);
    final result = <Book>[];
    final seen = <String>{};

    for (final subjects in subjectsByCategory.values) {
      for (final entry in subjects.entries) {
        final matches = entry.key.tags.any(
          (tag) => _normalize(tag) == normalized,
        );

        if (!matches) continue;

        for (final book in entry.value) {
          if (seen.add(book.id)) result.add(book);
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
  if (raw == null || raw.trim().isEmpty) return const [];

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
  if (raw == null || raw.trim().isEmpty) return const [];

  final result = <String>[];
  final seen = <String>{};

  for (final part in raw.split(RegExp(r'[\s,،;؛|\n]+'))) {
    final value = _cleanIndexValue(part);

    if (value.isEmpty) continue;

    final tag = '#${_normalize(value).replaceAll(' ', '_')}';

    if (seen.add(tag)) result.add(tag);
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

List<String> _makeTags(_SubjectRule rule) {
  return rule.keywords
      .map((word) => '#${_normalize(word).replaceAll(' ', '_')}')
      .toList();
}

List<_SubjectRule> _matchingRules(String title) {
  final normalized = _normalize(title);

  if (normalized.isEmpty) return const [];

  return _rules.where((rule) {
    return rule.keywords.any(
      (keyword) => normalized.contains(_normalize(keyword)),
    );
  }).toList();
}

/// Builds the subject and hashtag index from the current book records.
///
/// Explicit Excel subjects and hashtags take priority.
/// Legacy Persian-title rules are retained as a fallback.
SubjectIndex classifyBooks(List<Book> books) {
  final grouped =
      <String, Map<SubjectDefinition, List<Book>>>{};

  void addBook({
    required Book book,
    required String categoryId,
    required String title,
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
      id: '$categoryId:$normalizedTitle',
      categoryId: categoryId,
      categoryTitle: category.title,
      title: title,
      tags: List.unmodifiable(tags.toSet()),
      keywords: List.unmodifiable(keywords),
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
    final explicitTags = _splitHashtags(book.hashtags);

    if (explicitSubjects.isNotEmpty) {
      for (final subjectTitle in explicitSubjects) {
        final normalizedSubject = _normalize(subjectTitle);

        _SubjectRule? matchedRule;

        for (final rule in _rules) {
          if (_normalize(rule.title) == normalizedSubject ||
              rule.keywords.any(
                (keyword) =>
                    _normalize(keyword) == normalizedSubject,
              )) {
            matchedRule = rule;
            break;
          }
        }

        addBook(
          book: book,
          categoryId: matchedRule?.categoryId ?? 'other',
          title: matchedRule?.title ?? subjectTitle,
          tags: [
            '#${normalizedSubject.replaceAll(' ', '_')}',
            ...explicitTags,
            if (matchedRule != null) ..._makeTags(matchedRule),
          ],
          keywords: matchedRule?.keywords ?? [subjectTitle],
        );
      }

      continue;
    }

    final matchedRules =
        _matchingRules(book.persianTitle ?? '');

    for (final rule in matchedRules) {
      addBook(
        book: book,
        categoryId: rule.categoryId,
        title: rule.title,
        tags: [
          ..._makeTags(rule),
          ...explicitTags,
        ],
        keywords: rule.keywords,
      );
    }

    if (matchedRules.isEmpty) {
      for (final tag in explicitTags) {
        addBook(
          book: book,
          categoryId: 'other',
          title: tag.substring(1).replaceAll('_', ' '),
          tags: [tag],
          keywords: [tag],
        );
      }
    }
  }

  final orderedCategories =
      <String, Map<SubjectDefinition, List<Book>>>{};

  for (final category in subjectCategories) {
    final categorySubjects = grouped[category.id];

    if (categorySubjects == null ||
        categorySubjects.isEmpty) {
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
