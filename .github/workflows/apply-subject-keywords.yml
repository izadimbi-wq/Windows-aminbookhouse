#!/usr/bin/env python3
"""Apply the source-of-truth Subjects/Keywords index fix to either Aminbookhouse repo.

Run by GitHub Actions from the Flutter repository root. The patch is assertion-based:
it changes the index implementation and its tests only, then exits on any unexpected
source layout. No catalog data, IDs, covers, PDFs, branding, or release assets change.
"""
from pathlib import Path
import re
import sys

ROOT = Path.cwd()
INDEX = ROOT / "lib/services/subject_index.dart"
TEST = ROOT / "test/subject_index_test.dart"

DART_INDEX_SUFFIX = r"""
List<String> _sourceValues(String? raw, {required bool hashtags}) {
  if (raw == null || raw.trim().isEmpty) return const [];

  final pieces = raw.split(
    hashtags ? RegExp(r'[,،;؛|\s\n]+') : RegExp(r'[,،;؛|\n]+'),
  );
  final result = <String>[];
  final seen = <String>{};

  for (final piece in pieces) {
    var value = piece.trim();
    if (value.isEmpty) continue;
    if (hashtags) {
      value = value.replaceFirst(RegExp(r'^#+'), '');
      if (value.isEmpty) continue;
      value = '#$value';
    }
    final key = _normalize(value);
    if (key.isNotEmpty && seen.add(key)) result.add(value);
  }
  return result;
}

/// Builds the index exclusively from the Excel-backed bibliographic fields.
/// Persian titles are deliberately never used to invent subjects or keywords.
SubjectIndex classifyBooks(List<Book> books) {
  final grouped = <String, Map<SubjectDefinition, List<Book>>>{};

  for (final book in books) {
    final sourceSubjects = _sourceValues(book.subjects, hashtags: false);
    final sourceKeywords = _sourceValues(book.hashtags, hashtags: true);

    final entries = <String, String>{};
    for (final subject in sourceSubjects) {
      entries[_normalize(subject)] = subject;
    }

    // Keyword-only records remain discoverable in the index, without
    // fabricating a bibliographic Subject value.
    if (entries.isEmpty) {
      for (final tag in sourceKeywords) {
        final title = tag.substring(1);
        entries[_normalize(title)] = title;
      }
    }

    for (final sourceTitle in entries.values) {
      _SubjectRule? matchedRule;
      final normalized = _normalize(sourceTitle);
      for (final rule in _rules) {
        final candidates = <String>[rule.title, ...rule.keywords];
        if (candidates.any((candidate) {
          final normalizedCandidate = _normalize(candidate);
          return normalized == normalizedCandidate ||
              normalized.contains(normalizedCandidate);
        })) {
          matchedRule = rule;
          break;
        }
      }

      final categoryId = matchedRule?.categoryId ?? 'other';
      final category = subjectCategories.firstWhere(
        (item) => item.id == categoryId,
        orElse: () => subjectCategories.last,
      );
      final definition = SubjectDefinition(
        id: '$categoryId:$normalized',
        categoryId: categoryId,
        categoryTitle: category.title,
        title: sourceTitle,
        tags: List<String>.unmodifiable(sourceKeywords),
        keywords: List<String>.unmodifiable([
          sourceTitle,
          ...sourceKeywords.map((tag) => tag.substring(1)),
        ]),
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
  }

  final orderedCategories = <String, Map<SubjectDefinition, List<Book>>>{};
  for (final category in subjectCategories) {
    final categorySubjects = grouped[category.id];
    if (categorySubjects == null || categorySubjects.isEmpty) continue;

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
"""

DART_TEST = r"""import 'package:flutter_test/flutter_test.dart';

import 'package:aminbookhouse/models/book.dart';
import 'package:aminbookhouse/services/subject_index.dart';

void main() {
  test('does not infer Subjects from Persian or translated titles', () {
    const book = Book(
      id: 'title-only',
      title: 'A Book About Palestine',
      languageCode: 'en',
      persianTitle: 'فلسطین و مقاومت',
    );

    final index = classifyBooks(const [book]);
    expect(index.subjectsByCategory, isEmpty);
  });

  test('preserves exact Excel Subject values and automatically categorizes', () {
    const book = Book(
      id: 'subject-source',
      title: 'A Book',
      subjects: 'سیاست و اقتصاد؛ حقوق بین‌الملل',
    );

    final index = classifyBooks(const [book]);
    final allSubjects = index.subjectsByCategory.values
        .expand((group) => group.keys)
        .map((subject) => subject.title)
        .toSet();

    expect(allSubjects, containsAll(['سیاست و اقتصاد', 'حقوق بین‌الملل']));
    expect(index.subjectsByCategory['politics'], isNotNull);
  });

  test('preserves source Keywords and makes them discoverable', () {
    const book = Book(
      id: 'keyword-source',
      title: 'A Book',
      hashtags: '#Palestine #Resistance',
    );

    final index = classifyBooks(const [book]);
    final allSubjects = index.subjectsByCategory.values
        .expand((group) => group.entries)
        .toList();

    expect(allSubjects, hasLength(2));
    final tags = index.subjectsByCategory.values
        .expand((group) => group.keys)
        .expand((subject) => subject.tags)
        .toSet();
    expect(tags, containsAll(['#Palestine', '#Resistance']));
    expect(
      allSubjects.expand((entry) => entry.value).map((item) => item.id),
      contains('keyword-source'),
    );
  });

  test('supports multiple explicit Subjects for one book', () {
    const book = Book(
      id: 'multiple-subjects',
      title: 'A Book',
      subjects: 'سیاست، اقتصاد',
    );

    final index = classifyBooks(const [book]);
    final titles = index.subjectsByCategory.values
        .expand((group) => group.keys)
        .map((subject) => subject.title)
        .toSet();

    expect(titles, containsAll(['سیاست', 'اقتصاد']));
  });

  test('keeps translated editions with the same Subject as separate records', () {
    const arabic = Book(
      id: 'ar-edition-1',
      title: 'Arabic Edition',
      languageCode: 'ar',
      subjects: 'فلسطین و مقاومت',
    );
    const english = Book(
      id: 'en-edition-1',
      title: 'English Edition',
      languageCode: 'en',
      subjects: 'فلسطین و مقاومت',
    );

    final index = classifyBooks(const [arabic, english]);
    final group = index.subjectsByCategory.values
        .expand((category) => category.entries)
        .firstWhere((entry) => entry.key.title == 'فلسطین و مقاومت');

    expect(group.value, hasLength(2));
    expect(
      group.value.map((book) => book.id).toSet(),
      containsAll(['ar-edition-1', 'en-edition-1']),
    );
  });

  test('does not merge books with different internal record IDs', () {
    const first = Book(
      id: 'record-1',
      title: 'First edition',
      subjects: 'خانواده',
    );
    const second = Book(
      id: 'record-2',
      title: 'Second edition',
      subjects: 'خانواده',
    );

    final index = classifyBooks(const [first, second]);
    final group = index.subjectsByCategory.values
        .expand((category) => category.entries)
        .firstWhere((entry) => entry.key.title == 'خانواده');

    expect(group.value.map((book) => book.id).toSet(),
        containsAll(['record-1', 'record-2']));
  });
}
"""

def main() -> int:
    if not INDEX.is_file() or not TEST.is_file():
        print("Required subject index or test file is missing; no changes made.",
              file=sys.stderr)
        return 2

    original = INDEX.read_text(encoding="utf-8")
    marker = "SubjectIndex classifyBooks(List<Book> books)"
    if original.count(marker) != 1:
        print("Expected exactly one classifyBooks implementation; no changes made.",
              file=sys.stderr)
        return 1

    updated = original[:original.index(marker)] + DART_INDEX_SUFFIX.lstrip()
    # Existing imports, category definitions, rule tables, and model types are retained.
    INDEX.write_text(updated, encoding="utf-8", newline="\n")
    TEST.write_text(DART_TEST, encoding="utf-8", newline="\n")

    print("Updated:")
    print("  lib/services/subject_index.dart")
    print("  test/subject_index_test.dart")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
