
import 'package:flutter_test/flutter_test.dart';
import 'package:aminbookhouse/models/book.dart';
import 'package:aminbookhouse/services/subject_index.dart';

void main() {
  test('classifies imported Excel subjects', () {
    const book = Book(
      id: 'test-1',
      title: 'A Book',
      languageCode: 'en',
      persianTitle: 'عنوان فارسی کتاب',
      subjects: 'احکام، خمس',
    );

    final index = classifyBooks(const [book]);

    final subjects =
        index.subjectsByCategory['branches_of_religion']!;

    expect(
      subjects.keys.map((item) => item.title),
      containsAll(['احکام', 'خمس']),
    );

    final rulings = subjects.keys.firstWhere(
      (item) => item.title == 'احکام',
    );

    expect(rulings.tags, contains('#احکام'));
    expect(subjects[rulings]!.single.id, 'test-1');
  });

  test('does not infer subjects from Persian titles', () {
    const book = Book(
      id: 'test-title-only',
      title: 'A Book',
      persianTitle: 'احکام خمس سیاست اقتصاد',
    );

    final index = classifyBooks(const [book]);

    expect(index.subjectsByCategory, isEmpty);
    expect(index.allSubjects, isEmpty);
    expect(index.allHashtags, isEmpty);
  });

  test('does not confuse Hajj with Hijab', () {
    const hajjBook = Book(
      id: 'test-hajj',
      title: 'Hajj',
      subjects: 'حج',
    );

    const hijabBook = Book(
      id: 'test-hijab',
      title: 'Hijab',
      subjects: 'حجاب',
    );

    final index = classifyBooks(
      const [hajjBook, hijabBook],
    );

    final branches =
        index.subjectsByCategory['branches_of_religion'] ?? const {};

    final other =
        index.subjectsByCategory['other'] ?? const {};

    expect(
      branches.keys.any((item) => item.title == 'حج'),
      isTrue,
    );

    expect(
      branches.keys.any((item) => item.title == 'حجاب'),
      isFalse,
    );

    expect(
      other.keys.any((item) => item.title == 'حجاب'),
      isTrue,
    );

    expect(
      index.booksForSubject(
        'subject:branches_of_religion:حج',
      ).map((book) => book.id),
      ['test-hajj'],
    );
  });

  test('keeps editions independent by book ID', () {
    const arabicBook = Book(
      id: 'ar-edition-1',
      title: 'Arabic Edition',
      languageCode: 'ar',
      subjects: 'احکام خمس',
    );

    const englishBook = Book(
      id: 'en-edition-1',
      title: 'English Edition',
      languageCode: 'en',
      subjects: 'احکام خمس',
    );

    final index = classifyBooks(
      const [arabicBook, englishBook],
    );

    final branches =
        index.subjectsByCategory['branches_of_religion']!;

    final subject = branches.keys.firstWhere(
      (item) => item.title == 'احکام خمس',
    );

    expect(branches[subject], hasLength(2));

    expect(
      branches[subject]!.map((book) => book.id).toSet(),
      containsAll(['ar-edition-1', 'en-edition-1']),
    );
  });

  test('supports multiple imported subjects', () {
    const book = Book(
      id: 'test-multiple',
      title: 'A Book',
      subjects: 'سیاست، اقتصاد',
    );

    final index = classifyBooks(const [book]);

    final subjects =
        index.subjectsByCategory['politics_and_economics']!;

    expect(
      subjects.keys.map((item) => item.title),
      containsAll(['سیاست', 'اقتصاد']),
    );

    expect(
      subjects.values.every(
        (books) => books.single.id == book.id,
      ),
      isTrue,
    );
  });

  test('does not merge different record IDs', () {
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

    final index = classifyBooks(
      const [first, second],
    );

    final subjects =
        index.subjectsByCategory['family_and_society']!;

    final family = subjects.keys.firstWhere(
      (item) => item.title == 'خانواده',
    );

    expect(subjects[family], hasLength(2));

    expect(
      subjects[family]!.map((book) => book.id).toSet(),
      containsAll(['record-1', 'record-2']),
    );
  });

  test('puts unrecognized subjects in Other', () {
    const book = Book(
      id: 'test-other',
      title: 'A Book',
      subjects: 'موضوع ناشناخته',
    );

    final index = classifyBooks(const [book]);

    expect(
      index.subjectsByCategory['other']!.keys.single.title,
      'موضوع ناشناخته',
    );
  });

  test('supports multiple explicit categories separated by slash', () {
    const book = Book(
      id: 'test-multi-category',
      title: 'A Book',
      subjects: 'قرآن، اصول دین',
      subjectCategories:
          'quran_and_hadith / principles_of_faith',
    );

    final index = classifyBooks(const [book]);

    final quran =
        index.subjectsByCategory['quran_and_hadith'];

    final faith =
        index.subjectsByCategory['principles_of_faith'];

    expect(quran, isNotNull);
    expect(faith, isNotNull);

    expect(
      quran!.values.expand((books) => books)
          .where((item) => item.id == book.id),
      hasLength(2),
    );

    expect(
      faith!.values.expand((books) => books)
          .where((item) => item.id == book.id),
      hasLength(2),
    );
  });

  test('explicit categories take priority over automatic classification', () {
    const book = Book(
      id: 'test-explicit-priority',
      title: 'A Book',
      subjects: 'حج',
      subjectCategories: 'quran_and_hadith',
    );

    final index = classifyBooks(const [book]);

    expect(
      index.subjectsByCategory['quran_and_hadith'],
      isNotNull,
    );

    expect(
      index.subjectsByCategory['branches_of_religion'],
      isNull,
    );

    expect(
      index.booksForSubject(
        'subject:quran_and_hadith:حج',
      ).map((item) => item.id),
      ['test-explicit-priority'],
    );
  });

  test('accepts Persian category labels', () {
    const book = Book(
      id: 'test-persian-category',
      title: 'A Book',
      subjects: 'قرآن',
      subjectCategories: 'قرآن و حدیث',
    );

    final index = classifyBooks(const [book]);

    expect(
      index.subjectsByCategory['quran_and_hadith'],
      isNotNull,
    );

    expect(
      index.subjectsByCategory['other'],
      isNull,
    );
  });

  test('does not duplicate a book within one category', () {
    const book = Book(
      id: 'test-no-duplicate',
      title: 'A Book',
      subjects: 'قرآن، قرآن',
      subjectCategories: 'quran_and_hadith',
    );

    final index = classifyBooks(const [book]);

    final quran =
        index.subjectsByCategory['quran_and_hadith']!;

    for (final books in quran.values) {
      expect(
        books.where((item) => item.id == book.id),
        hasLength(1),
      );
    }
  });
  test('adds new Excel subject categories without replacing the fixed taxonomy', () {
    const book = Book(
      id: 'test-custom-category',
      title: 'A Book',
      subjects: 'موضوع آزمایشی',
      subjectCategories: 'زتا۹۸۷',
    );

    final index = classifyBooks(const [book]);
    const customId = 'custom:زتا۹۸۷';

    expect(index.categories.length, subjectCategories.length + 1);
    expect(
      index.categories.any(
        (category) =>
            category.id == customId &&
            category.title == 'زتا۹۸۷',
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
