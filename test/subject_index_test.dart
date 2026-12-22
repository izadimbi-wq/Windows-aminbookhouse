import 'package:flutter_test/flutter_test.dart';
import 'package:aminbookhouse/models/book.dart';
import 'package:aminbookhouse/services/subject_index.dart';

void main() {
  test('reads arbitrary categories only from SubjectCategory', () {
    const book = Book(
      id: 'excel-1',
      title: 'Book',
      subjects: 'قرآن، تفسیر',
      subjectCategories: 'مطالعات نو / پژوهش‌های تازه',
    );
    final index = classifyBooks(const [book]);
    expect(index.categories.map((item) => item.title),
        ['مطالعات نو', 'پژوهش‌های تازه']);
    expect(index.subjectsByCategory.keys, hasLength(2));
    expect(index.allSubjects.map((item) => item.title),
        containsAll(['قرآن', 'تفسیر']));
  });

  test('does not infer a category from Subjects or Hashtags', () {
    const book = Book(
      id: 'no-category',
      title: 'Book',
      subjects: 'قرآن، احکام، سیاست',
      hashtags: '#قرآن #سیاست',
    );
    final index = classifyBooks(const [book]);
    expect(index.categories, isEmpty);
    expect(index.subjectsByCategory, isEmpty);
  });

  test('keeps an Excel category visible even without Subjects', () {
    const book = Book(
      id: 'empty-subjects',
      title: 'Book',
      subjectCategories: 'دسته تازه',
    );
    final index = classifyBooks(const [book]);
    expect(index.categories, hasLength(1));
    expect(index.categories.single.title, 'دسته تازه');
    expect(index.subjectsByCategory, isEmpty);
  });

  test('deduplicates slash-separated categories and preserves order', () {
    const book = Book(
      id: 'multi',
      title: 'Book',
      subjects: 'موضوع',
      subjectCategories: 'اول / دوم / اول',
    );
    final index = classifyBooks(const [book]);
    expect(index.categories.map((item) => item.title), ['اول', 'دوم']);
    expect(index.subjectsByCategory, hasLength(2));
  });

  test('supports nested Excel category paths', () {
    const book = Book(
      id: 'nested',
      title: 'Book',
      subjects: 'موضوع',
      subjectCategories: 'ریشه > شاخه',
    );
    final index = classifyBooks(const [book]);
    final parent = index.categories.firstWhere((item) => item.title == 'ریشه');
    final child = index.categories.firstWhere((item) => item.title == 'شاخه');
    expect(child.parentId, parent.id);
    expect(index.subjectsByCategory.keys, contains(child.id));
  });

  test('does not merge books with different record IDs', () {
    const first = Book(id: 'one', title: 'One', subjects: 'موضوع', subjectCategories: 'دسته');
    const second = Book(id: 'two', title: 'Two', subjects: 'موضوع', subjectCategories: 'دسته');
    final index = classifyBooks(const [first, second]);
    final group = index.subjectsByCategory.values.single;
    expect(group.values.single.map((book) => book.id), ['one', 'two']);
  });
}
