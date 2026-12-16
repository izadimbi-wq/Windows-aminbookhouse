import 'package:flutter_test/flutter_test.dart';

import 'package:aminbookhouse/models/book.dart';
import 'package:aminbookhouse/services/subject_index.dart';

void main() {
  test('indexes imported subjects and hashtags independently of titles', () {
    const book = Book(
      id: 'test-1',
      title: 'A Book',
      languageCode: 'en',
      persianTitle: 'عنوانی که نباید مبنای موضوع باشد',
      subjects: 'احکام, خمس',
      hashtags: '#فقه #عبادات',
    );

    final index = classifyBooks(const [book]);
    final branches = index.subjectsByCategory['branches_of_religion']!;

    expect(
      branches.keys.map((item) => item.title),
      containsAll(['احکام', 'خمس']),
    );

    final rulings = branches.keys.firstWhere((item) => item.title == 'احکام');
    expect(rulings.tags, contains('#احکام'));
    expect(branches[rulings]!.single.id, 'test-1');

    final other = index.subjectsByCategory['other']!;
    expect(
      other.keys.map((item) => item.title),
      containsAll(['فقه', 'عبادات']),
    );
  });

  test('preserves multi-word hashtags and splits subjects on slash', () {
    const book = Book(
      id: 'test-phrases',
      title: 'Phrase test',
      subjects: 'سیاست/اقتصاد/خانواده',
      hashtags: '#نامه ها #ادبیات کودک',
    );

    final index = classifyBooks(const [book]);
    final allTags = index.allHashtags.toSet();

    expect(allTags, contains('#نامه ها'));
    expect(allTags, contains('#ادبیات کودک'));
    expect(allTags, isNot(contains('#نامه')));
    expect(allTags, isNot(contains('#ها')));

    final politics = index.subjectsByCategory['politics_and_economics']!;
    expect(politics.keys.map((item) => item.title),
        containsAll(['سیاست', 'اقتصاد']));
    final family = index.subjectsByCategory['family_and_society']!;
    expect(family.keys.map((item) => item.title), contains('خانواده'));
  });

  test('does not confuse Hajj with Hijab', () {
    const hajj = Book(
      id: 'hajj-book',
      title: 'Hajj',
      subjects: 'حج',
    );
    const hijab = Book(
      id: 'hijab-book',
      title: 'Hijab',
      subjects: 'حجاب',
    );

    final index = classifyBooks(const [hajj, hijab]);
    final branches = index.subjectsByCategory['branches_of_religion']!;
    final other = index.subjectsByCategory['other']!;

    expect(branches.keys.any((item) => item.title == 'حج'), isTrue);
    expect(other.keys.any((item) => item.title == 'حجاب'), isTrue);
    expect(branches.values.expand((books) => books).map((b) => b.id),
        isNot(contains('hijab-book')));
  });

  test('does not infer subjects from unmatched titles', () {
    const book = Book(
      id: 'test-2',
      title: 'An Unclassified Book',
      persianTitle: 'احکام خمس',
    );

    final index = classifyBooks(const [book]);
    expect(index.subjectsByCategory, isEmpty);
  });

  test('keeps editions with the same imported subject independent', () {
    const first = Book(
      id: 'ar-edition-1',
      title: 'Arabic Edition',
      languageCode: 'ar',
      subjects: 'احکام',
    );
    const second = Book(
      id: 'en-edition-1',
      title: 'English Edition',
      languageCode: 'en',
      subjects: 'احکام',
    );

    final index = classifyBooks(const [first, second]);
    final branches = index.subjectsByCategory['branches_of_religion']!;
    final rulings = branches.keys.firstWhere((item) => item.title == 'احکام');

    expect(branches[rulings], hasLength(2));
    expect(
      branches[rulings]!.map((book) => book.id).toSet(),
      containsAll(['ar-edition-1', 'en-edition-1']),
    );
  });

  test('supports multiple imported subjects for one book', () {
    const book = Book(
      id: 'test-multiple',
      title: 'A Book',
      subjects: 'سیاست, اقتصاد',
    );

    final index = classifyBooks(const [book]);
    final politics = index.subjectsByCategory['politics_and_economics']!;

    expect(
      politics.keys.map((item) => item.title),
      containsAll(['سیاست', 'اقتصاد']),
    );
    expect(politics.values.expand((books) => books).map((b) => b.id).toSet(),
        {'test-multiple'});
  });

  test('does not merge books with different record IDs', () {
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
    final culture = index.subjectsByCategory['family_and_society']!;
    final family = culture.keys.firstWhere((item) => item.title == 'خانواده');

    expect(culture[family], hasLength(2));
    expect(
      culture[family]!.map((book) => book.id).toSet(),
      containsAll(['record-1', 'record-2']),
    );
  });
}
