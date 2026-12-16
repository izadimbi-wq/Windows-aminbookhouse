import '../models/book.dart';

class SubjectCategory {
  const SubjectCategory({required this.id, required this.title});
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
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SubjectDefinition && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

class SubjectIndex {
  const SubjectIndex({required this.categories, required this.subjectsByCategory});
  final List<SubjectCategory> categories;
  final Map<String, Map<SubjectDefinition, List<Book>>> subjectsByCategory;

  List<SubjectDefinition> get allSubjects =>
      subjectsByCategory.values.expand((group) => group.keys).toList();

  List<String> get allHashtags {
    final result = <String>{};
    for (final group in subjectsByCategory.values) {
      for (final subject in group.keys) {
        result.addAll(subject.tags);
      }
    }
    return result.toList()..sort();
  }

  List<Book> booksForSubject(String id) {
    for (final group in subjectsByCategory.values) {
      for (final entry in group.entries) {
        if (entry.key.id == id) return entry.value;
      }
    }
    return const [];
  }

  List<Book> booksForHashtag(String hashtag) {
    final wanted = _normalize(
      hashtag.replaceAll(RegExp(r'^#+'), '').replaceAll('_', ' '),
    );
    final result = <Book>[];
    final seen = <String>{};
    for (final group in subjectsByCategory.values) {
      for (final entry in group.entries) {
        final matches = entry.key.tags.any(
          (tag) => _normalize(
            tag.replaceAll(RegExp(r'^#+'), '').replaceAll('_', ' '),
          ) == wanted,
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

class _CategoryRule {
  const _CategoryRule(this.id, this.aliases);
  final String id;
  final List<String> aliases;
}

/// Approved canonical taxonomy: exactly 13 main categories plus Other.
const List<SubjectCategory> subjectCategories = [
  SubjectCategory(id: 'principles_of_faith', title: 'Principles of Faith (Usul al-Din)'),
  SubjectCategory(id: 'branches_of_religion', title: 'Branches of Religion (Furu al-Din)'),
  SubjectCategory(id: 'quran_and_hadith', title: 'Quran and Hadith'),
  SubjectCategory(id: 'philosophy_and_logic', title: 'Philosophy and Logic'),
  SubjectCategory(id: 'politics_and_economics', title: 'Politics and Economics'),
  SubjectCategory(id: 'culture_arts_music', title: 'Culture, Arts and Music'),
  SubjectCategory(id: 'literature_memoirs', title: 'Poetry, Literature, Memoirs and Biography'),
  SubjectCategory(id: 'books_and_reading', title: 'Books and Reading'),
  SubjectCategory(id: 'family_and_society', title: 'Family and Society'),
  SubjectCategory(id: 'islamic_education', title: 'Islamic Education and Upbringing'),
  SubjectCategory(id: 'seminaries_universities', title: 'Religious Seminaries and Universities'),
  SubjectCategory(id: 'science_and_technology', title: 'Science and Technology'),
  SubjectCategory(id: 'law_and_human_rights', title: 'Law, Human Rights and International Relations'),
  SubjectCategory(id: 'other', title: 'Other'),
];

String _normalize(String value) => value
    .trim()
    .replaceAll('ي', 'ی')
    .replaceAll('ك', 'ک')
    .replaceAll('ۀ', 'ه')
    .replaceAll('ة', 'ه')
    .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
    .replaceAll(RegExp(r'[\u200c\u200f\u202a-\u202e]'), ' ')
    .replaceAll(RegExp(r'[_-]+'), ' ')
    .replaceAll(RegExp(r'[.,:!?(){}"«»]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .toLowerCase();

String _clean(String value) =>
    value.replaceAll(RegExp(r'^#+'), '').replaceAll('_', ' ').trim();

List<String> _split(String? raw, {required bool spaces}) {
  if (raw == null || raw.trim().isEmpty) return const [];
  // Hashtags are complete phrases; only a new # starts another keyword.
  // Subjects use slash as the preferred separator; commas remain accepted
  // for backward compatibility with older workbooks.
  final parts = raw.split(
    spaces ? '#' : RegExp(r'[/,،;؛|\n\r]+'),
  );
  final result = <String>[];
  final seen = <String>{};
  for (final part in parts) {
    final value = _clean(part);
    final key = _normalize(value);
    if (value.isNotEmpty && seen.add(key)) result.add(value);
  }
  return result;
}

const List<_CategoryRule> _rules = [
  _CategoryRule('principles_of_faith', [
    'principles of faith', 'usul al din', 'usuluddin', 'اصول دین',
    'توحید', 'خداشناسی', 'عدل الهی', 'نبوت', 'امامت', 'معاد',
    'عقاید', 'اعتقادات', 'tawhid', 'tauhid', 'divine unity',
    'divine justice', 'prophethood', 'imamate', 'resurrection',
  ]),
  _CategoryRule('branches_of_religion', [
    'branches of religion', 'furu al din', 'فروع دین', 'احکام', 'فقه',
    'مسائل شرعی', 'نماز', 'روزه', 'حج', 'جهاد', 'خمس', 'زکات',
    'وضو', 'غسل', 'تولی', 'تبری', 'امر به معروف', 'نهی از منکر',
    'عبادات', 'فتاوا', 'استفتائات', 'islamic jurisprudence', 'fiqh',
    'prayer', 'fasting', 'hajj', 'khums', 'zakat', 'wudu', 'ghusl',
  ]),
  _CategoryRule('quran_and_hadith', [
    'quran', 'koran', 'hadith', 'tafsir', 'quranic', 'علوم قرآنی',
    'قرآن', 'قرآنی', 'تفسیر', 'ترجمه قرآن', 'علوم قرآن', 'حدیث',
    'احادیث', 'روایت', 'روایات', 'نهج البلاغه', 'صحیفه سجادیه',
    'علم رجال', 'درایه', 'بلاغت',
  ]),
  _CategoryRule('philosophy_and_logic', [
    'philosophy', 'philosophical', 'logic', 'منطق', 'فلسفه', 'فلسفی',
    'فلسفه اسلامی', 'فلسفه دین', 'فلسفه اخلاق', 'فلسفه سیاسی',
    'حکمت', 'عرفان نظری',
  ]),
  _CategoryRule('politics_and_economics', [
    'politics', 'political', 'economics', 'economic', 'government',
    'political science', 'سیاست', 'سیاسی', 'اندیشه سیاسی', 'حکومت',
    'حکمرانی', 'نظام سیاسی', 'اقتصاد', 'اقتصادی', 'اقتصاد اسلامی',
    'سیاست خارجی', 'انقلاب اسلامی', 'مقاومت', 'فلسطین', 'قدس',
    'صهیونیسم',
  ]),
  _CategoryRule('culture_arts_music', [
    'culture', 'arts', 'art', 'music', 'cinema', 'film', 'theatre',
    'theater', 'performing arts', 'visual arts', 'sports', 'entertainment',
    'فرهنگ', 'فرهنگی', 'هنر', 'هنری', 'موسیقی', 'سینما', 'فیلم',
    'تئاتر', 'نمایش', 'هنرهای نمایشی', 'هنرهای تجسمی', 'نقاشی',
    'نگارگری', 'خوشنویسی', 'عکاسی', 'صنایع دستی', 'ورزش', 'سرگرمی',
  ]),
  _CategoryRule('literature_memoirs', [
    'poetry', 'poem', 'literature', 'memoir', 'memoirs', 'biography',
    'autobiography', 'fiction', 'novel', 'short story', 'literary',
    'شعر', 'شاعر', 'ادبیات', 'ادبیات فارسی', 'ادبیات عرب', 'داستان',
    'رمان', 'قصه', 'خاطرات', 'زندگی نامه', 'زندگینامه', 'شرح حال',
    'سیره', 'تراجم', 'نقد ادبی', 'دیوان',
  ]),
  _CategoryRule('books_and_reading', [
    'books and reading', 'bibliography', 'libraries', 'reading',
    'publishing', 'کتاب', 'کتابخوانی', 'کتاب شناسی', 'کتابشناسی',
    'کتابخانه', 'کتابداری', 'نشر', 'انتشارات', 'مطالعه', 'فهرست نویسی',
  ]),
  _CategoryRule('family_and_society', [
    'family', 'society', 'social', 'sociology', 'community',
    'خانواده', 'اجتماع', 'اجتماعی', 'جامعه', 'جامعه شناسی',
    'روابط اجتماعی', 'زن', 'زنان', 'کودک', 'کودکان', 'جوانان',
    'سبک زندگی', 'آسیب اجتماعی', 'مسائل اجتماعی',
  ]),
  _CategoryRule('islamic_education', [
    'islamic education', 'religious education', 'upbringing',
    'islamic upbringing', 'تربیت اسلامی', 'آموزش اسلامی',
    'تعلیم و تربیت', 'تعلیم', 'تربیت', 'اخلاق اسلامی', 'اخلاق',
    'معارف اسلامی', 'تبلیغ دینی', 'آموزش دینی',
  ]),
  _CategoryRule('seminaries_universities', [
    'seminary', 'seminaries', 'hawza', 'hawzah', 'university',
    'universities', 'academic', 'higher education', 'حوزه علمیه',
    'حوزه های علمیه', 'حوزوی', 'طلبه', 'طلاب', 'دانشگاه',
    'دانشگاهی', 'دانشجو', 'علوم حوزوی', 'علوم دانشگاهی',
  ]),
  _CategoryRule('science_and_technology', [
    'science', 'technology', 'natural sciences', 'mathematics', 'math',
    'physics', 'chemistry', 'biology', 'medicine', 'health',
    'computer science', 'information technology', 'engineering',
    'environment', 'ecology', 'artificial intelligence',
    'علوم طبیعی', 'علوم تجربی', 'ریاضیات', 'ریاضی', 'فیزیک', 'شیمی',
    'زیست شناسی', 'پزشکی', 'سلامت', 'بهداشت', 'علوم رایانه',
    'کامپیوتر', 'فناوری اطلاعات', 'مهندسی', 'فناوری', 'تکنولوژی',
    'محیط زیست', 'بوم شناسی', 'هوش مصنوعی', 'نجوم', 'زمین شناسی',
    'کشاورزی',
  ]),
  _CategoryRule('law_and_human_rights', [
    'law', 'legal', 'human rights', 'international relations',
    'international law', 'civil rights', 'political rights', 'diplomacy',
    'criminal justice', 'حقوق', 'حقوقی', 'حقوق بشر', 'حقوق بین الملل',
    'روابط بین الملل', 'دیپلماسی', 'عدالت کیفری', 'حقوق شهروندی',
    'حقوق مدنی', 'حقوق سیاسی', 'سازمان ملل', 'صلح و منازعه',
  ]),
];

String _makeTag(String value) =>
    '#${_normalize(value).replaceAll(' ', '_')}';

String? _categoryForSubject(String subject) {
  final normalized = _normalize(subject);
  if (normalized.isEmpty) return null;
  String? bestId;
  var bestLength = 0;
  for (final rule in _rules) {
    for (final alias in rule.aliases) {
      final phrase = _normalize(alias);
      if (phrase.isEmpty) continue;
      final matches = normalized == phrase ||
          (' $normalized ').contains(' $phrase ');
      if (matches && phrase.length > bestLength) {
        bestId = rule.id;
        bestLength = phrase.length;
      }
    }
  }
  return bestId;
}

SubjectIndex classifyBooks(List<Book> books) {
  final grouped = <String, Map<SubjectDefinition, List<Book>>>{};

  for (final book in books) {
    final subjects = _split(book.subjects, spaces: false);
    final importedKeywords = _split(book.hashtags, spaces: true);

    for (final value in subjects) {
      final categoryId = _categoryForSubject(value) ?? 'other';
      final category =
          subjectCategories.firstWhere((item) => item.id == categoryId);
      final normalized = _normalize(value);
      final definition = SubjectDefinition(
        id: 'subject:$categoryId:$normalized',
        categoryId: categoryId,
        categoryTitle: category.title,
        title: value,
        tags: List.unmodifiable([_makeTag(value)]),
        keywords: List.unmodifiable([value]),
      );
      final group = grouped.putIfAbsent(
        categoryId,
        () => <SubjectDefinition, List<Book>>{},
      );
      final related = group.putIfAbsent(definition, () => <Book>[]);
      if (!related.any((item) => item.id == book.id)) related.add(book);
    }

    // Preserve the existing independent keyword index; keywords do not
    // determine or alter a book's bibliographic subject category.
    for (final value in importedKeywords) {
      final normalized = _normalize(value);
      if (normalized.isEmpty) continue;
      const categoryId = 'other';
      final category = subjectCategories.last;
      final definition = SubjectDefinition(
        id: 'keyword:${book.id}:$normalized',
        categoryId: categoryId,
        categoryTitle: category.title,
        title: value,
        tags: List.unmodifiable([_makeTag(value)]),
        keywords: List.unmodifiable([value]),
      );
      final group = grouped.putIfAbsent(
        categoryId,
        () => <SubjectDefinition, List<Book>>{},
      );
      final related = group.putIfAbsent(definition, () => <Book>[]);
      if (!related.any((item) => item.id == book.id)) related.add(book);
    }
  }

  final ordered = <String, Map<SubjectDefinition, List<Book>>>{};
  for (final category in subjectCategories) {
    final group = grouped[category.id];
    if (group == null || group.isEmpty) continue;
    final entries = group.entries.toList()
      ..sort((a, b) => a.key.title.compareTo(b.key.title));
    ordered[category.id] = {
      for (final entry in entries)
        entry.key: List<Book>.unmodifiable(entry.value),
    };
  }
  return SubjectIndex(categories: subjectCategories, subjectsByCategory: ordered);
}
