
import 'package:flutter_test/flutter_test.dart';

import 'package:aminbookhouse/models/book.dart';
import 'package:aminbookhouse/services/subject_index.dart';

void main() {
  test('extracts subjects and hashtags from Persian titles', () {
    const book = Book(
      id: 'test-1',
      title: 'A Book',
      languageCode: 'en',
      persianTitle: 'احکام خمس',
    );

    final index = classifyBooks(const [book]);

    final subjects = index.subjectsByCategory['branches']!;

    expect(subjects.keys.map((item) => item.title),
        containsAll(['احکام', 'خمس']));

    final rulings = subjects.keys.firstWhere(
      (item) => item.title == 'احکام',
    );

    expect(rulings.tags, contains('#احکام'));
    expect(subjects[rulings]!.single.id, 'test-1');
  });

  test('does not confuse Hajj with Hijab', () {
    const book = Book(
      id: 'test-hijab',
      title: 'Hijab',
      persianTitle: 'حجاب',
    );

    final index = classifyBooks(const [book]);

    final branchSubjects =
        index.subjectsByCategory['branches'] ?? const {};

    expect(
      branchSubjects.keys.any((item) => item.title == 'حج'),
      isFalse,
    );

    final cultureSubjects =
        index.subjectsByCategory['culture'] ?? const {};

    expect(
      cultureSubjects.keys.any((item) => item.title == 'زن و خانواده'),
      isTrue,
    );
  });

  test('does not invent subjects for unmatched titles', () {
    const book = Book(
      id: 'test-2',
      title: 'An Unclassified Book',
      persianTitle: 'عنوانی بدون کلیدواژه موضوعی مشخص',
    );

    final index = classifyBooks(const [book]);

    expect(index.subjectsByCategory, isEmpty);
  });

  test('keeps editions with the same Persian title independent', () {
    const arabicBook = Book(
      id: 'ar-edition-1',
      title: 'Arabic Edition',
      languageCode: 'ar',
      persianTitle: 'احکام خمس',
    );

    const englishBook = Book(
      id: 'en-edition-1',
      title: 'English Edition',
      languageCode: 'en',
      persianTitle: 'احکام خمس',
    );

    final index = classifyBooks(
      const [arabicBook, englishBook],
    );

    final subjects = index.subjectsByCategory['branches']!;

    final rulings = subjects.keys.firstWhere(
      (item) => item.title == 'احکام',
    );

    final relatedBooks = subjects[rulings]!;

    expect(relatedBooks, hasLength(2));
    expect(
      relatedBooks.map((book) => book.id).toSet(),
      containsAll(['ar-edition-1', 'en-edition-1']),
    );
  });

  test('supports multiple subjects for one book', () {
    const book = Book(
      id: 'test-multiple',
      title: 'A Book',
      persianTitle: 'سیاست و اقتصاد',
    );

    final index = classifyBooks(const [book]);

    final subjects = index.subjectsByCategory['politics']!;

    expect(
      subjects.keys.map((item) => item.title),
      containsAll(['سیاست', 'اقتصاد']),
    );
  });

  test('does not merge books with different record IDs', () {
    const first = Book(
      id: 'record-1',
      title: 'First edition',
      persianTitle: 'خانواده',
    );

    const second = Book(
      id: 'record-2',
      title: 'Second edition',
      persianTitle: 'خانواده',
    );

    final index = classifyBooks(const [first, second]);

    final subjects = index.subjectsByCategory['culture']!;

    final family = subjects.keys.firstWhere(
      (item) => item.title == 'خانواده',
    );

    expect(subjects[family], hasLength(2));
    expect(
      subjects[family]!.map((book) => book.id).toSet(),
      containsAll(['record-1', 'record-2']),
    );
  });
  test('adds new Excel subject categories without replacing the fixed taxonomy', () {
    const book = Book(
      id: 'test-custom-category',
      title: 'A Book',
      subjects: 'موضوع آزمایشی',
      subjectCategories: 'طبقه‌بندی آزمایشی زتا ۹۸۷',
    );

    final index = classifyBooks(const [book]);
    const customId = 'custom:طبقه‌بندی آزمایشی زتا ۹۸۷';

    expect(index.categories.length, subjectCategories.length + 1);
    expect(
      index.categories.any(
        (category) =>
            category.id == customId &&
            category.title == 'طبقه‌بندی آزمایشی زتا ۹۸۷',
      ),
      isTrue,
    );
    expect(
      index.subjectsByCategory[customId]!.keys.single.title,
      'موضوع آزمایشی',
    );
    expect(
      index.subjectsByCategory[customId]!.values.single.single.id,
      book.id,
    );
    expect(
      index.categories.map((category) => category.id),
      containsAll(subjectCategories.map((category) => category.id)),
    );
  });


  test('preserves parent and child categories from Excel paths', () {
    const book = Book(
      id: 'test-hierarchical-category',
      title: 'A Book',
      subjects: 'نماز جمعه، نماز عید فطر',
      subjectCategories:
          'خطبه‌ها > نماز جمعه / خطبه‌ها > نماز عید فطر',
    );

    final index = classifyBooks(const [book]);
    final parent = index.categories.firstWhere(
      (category) => category.title == 'خطبه‌ها',
    );
    final children = index.categories
        .where((category) => category.parentId == parent.id)
        .map((category) => category.title)
        .toSet();

    expect(children, containsAll(['نماز جمعه', 'نماز عید فطر']));
    expect(
      index.subjectsByCategory['${parent.id}::نماز جمعه'],
      isNotNull,
    );
    expect(
      index.subjectsByCategory['${parent.id}::نماز عید فطر'],
      isNotNull,
    );
  });


}
