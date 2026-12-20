
import '../models/book.dart';

class SubjectCategory {
  const SubjectCategory({
    required this.id,
    required this.title,
    this.description = '',
    this.parentId,
  });

  final String id;
  final String title;
  final String description;
  final String? parentId;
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
  const SubjectIndex({
    required this.categories,
    required this.subjectsByCategory,
  });

  final List<SubjectCategory> categories;
  final Map<String, Map<SubjectDefinition, List<Book>>>
      subjectsByCategory;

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

/// Canonical taxonomy: 13 approved categories + Other.
/// IDs are stable and independent of interface language.
const List<SubjectCategory> subjectCategories = [
  SubjectCategory(
    id: 'principles_of_faith',
    title: 'Principles of Faith',
    description: 'اصول دین و مباحث اعتقادی',
  ),
  SubjectCategory(
    id: 'branches_of_religion',
    title: 'Branches of Religion',
    description: 'فروع دین، احکام و عبادات',
  ),
  SubjectCategory(
    id: 'quran_and_hadith',
    title: 'Quran and Hadith',
    description: 'قرآن، تفسیر و حدیث',
  ),
  SubjectCategory(
    id: 'philosophy_and_logic',
    title: 'Philosophy and Logic',
    description: 'فلسفه، منطق و حکمت',
  ),
  SubjectCategory(
    id: 'politics_and_economics',
    title: 'Politics and Economics',
    description: 'سیاست، حکومت و اقتصاد',
  ),
  SubjectCategory(
    id: 'culture_arts_music',
    title: 'Culture, Arts and Music',
    description: 'فرهنگ، هنر، موسیقی و ورزش',
  ),
  SubjectCategory(
    id: 'literature_memoirs',
    title: 'Literature, Memoirs and Biography',
    description: 'شعر، ادبیات، خاطرات و زندگی‌نامه',
  ),
  SubjectCategory(
    id: 'books_and_reading',
    title: 'Books and Reading',
    description: 'کتاب، کتاب‌شناسی و کتاب‌خوانی',
  ),
  SubjectCategory(
    id: 'family_and_society',
    title: 'Family and Society',
    description: 'خانواده و مسائل اجتماعی',
  ),
  SubjectCategory(
    id: 'islamic_education',
    title: 'Islamic Education',
    description: 'آموزش و تربیت اسلامی',
  ),
  SubjectCategory(
    id: 'seminaries_universities',
    title: 'Seminaries and Universities',
    description: 'حوزه‌های علمیه و دانشگاه‌ها',
  ),
  SubjectCategory(
    id: 'science_and_technology',
    title: 'Science and Technology',
    description: 'علوم و فناوری',
  ),
  SubjectCategory(
    id: 'law_and_human_rights',
    title: 'Law and Human Rights',
    description: 'حقوق، حقوق بشر و روابط بین‌الملل',
  ),
  SubjectCategory(
    id: 'other',
    title: 'Other',
    description: 'موضوعات بررسی‌نشده یا خارج از دسته‌های اصلی',
  ),
];

const List<_CategoryRule> _rules = [
  _CategoryRule('principles_of_faith', [
    'principles of faith', 'usul al din', 'اصول دین', 'أصول الدين',
    'اصولِ دین', 'Principios de la fe', 'İmanın əsasları',
    'İnanç Esasları', 'توحید', 'خداشناسی', 'عدل الهی', 'نبوت',
    'امامت', 'معاد', 'عقاید', 'اعتقادات', 'tawhid', 'tauhid',
    'divine unity', 'divine justice', 'prophethood', 'imamate',
    'resurrection',
  ]),
  _CategoryRule('branches_of_religion', [
    'branches of religion', 'furu al din', 'فروع دین', 'فروع الدين',
    'فروعِ دین', 'Ramas de la religión', 'Dinin hökmləri',
    'Dinin Uygulama Esasları', 'احکام', 'فقه', 'مسائل شرعی',
    'نماز', 'روزه', 'حج', 'جهاد', 'خمس', 'زکات', 'وضو', 'غسل',
    'تولی', 'تبری', 'امر به معروف', 'نهی از منکر', 'عبادات',
    'فتاوا', 'استفتائات', 'islamic jurisprudence', 'fiqh',
    'prayer', 'fasting', 'hajj', 'khums', 'zakat', 'wudu', 'ghusl',
  ]),
  _CategoryRule('quran_and_hadith', [
    'quran and hadith', 'quran', 'koran', 'hadith', 'tafsir',
    'quranic', 'قرآن', 'قرآنی', 'تفسیر', 'ترجمه قرآن', 'علوم قرآن',
    'حدیث', 'احادیث', 'روایت', 'روایات', 'نهج البلاغه',
    'صحیفه سجادیه', 'علم رجال', 'درایه', 'بلاغت',
    'علوم القرآن والحديث', 'قرآن اور حدیث',
    'Estudios coránicos y hadices', 'Quran və hədis',
    'Kur’an ve Hadis',
  ]),
  _CategoryRule('philosophy_and_logic', [
    'philosophy and logic', 'philosophy', 'philosophical', 'logic',
    'منطق', 'فلسفه', 'فلسفی', 'فلسفه اسلامی', 'فلسفه دین',
    'فلسفه اخلاق', 'فلسفه سیاسی', 'حکمت', 'عرفان نظری',
    'الفلسفة والمنطق', 'فلسفہ اور منطق', 'Filosofía y lógica',
    'Fəlsəfə və məntiq', 'Felsefe ve Mantık',
  ]),
  _CategoryRule('politics_and_economics', [
    'politics and economics', 'politics', 'political', 'economics',
    'economic', 'government', 'political science', 'سیاست', 'سیاسی',
    'اندیشه سیاسی', 'حکومت', 'حکمرانی', 'نظام سیاسی', 'اقتصاد',
    'اقتصادی', 'اقتصاد اسلامی', 'سیاست خارجی', 'انقلاب اسلامی',
    'مقاومت', 'فلسطین', 'قدس', 'صهیونیسم', 'السياسة والاقتصاد',
    'سیاست اور معیشت', 'Política y economía',
    'Siyasət və iqtisadiyyat', 'Siyaset ve Ekonomi',
  ]),
  _CategoryRule('culture_arts_music', [
    'culture arts music', 'culture', 'arts', 'art', 'music',
    'cinema', 'film', 'theatre', 'theater', 'performing arts',
    'visual arts', 'sports', 'entertainment', 'فرهنگ', 'فرهنگی',
    'هنر', 'هنری', 'موسیقی', 'سینما', 'فیلم', 'تئاتر', 'نمایش',
    'هنرهای نمایشی', 'هنرهای تجسمی', 'نقاشی', 'نگارگری',
    'خوشنویسی', 'عکاسی', 'صنایع دستی', 'ورزش', 'سرگرمی',
    'الثقافة والفنون والموسيقى', 'ثقافت، فنون اور موسیقی',
    'Cultura, artes y música',
    'Mədəniyyət, incəsənət və musiqi', 'Kültür, Sanat ve Müzik',
  ]),
  _CategoryRule('literature_memoirs', [
    'literature memoirs biography', 'poetry', 'poem', 'literature',
    'memoir', 'memoirs', 'biography', 'autobiography', 'fiction',
    'novel', 'short story', 'literary', 'شعر', 'شاعر', 'ادبیات',
    'ادبیات فارسی', 'ادبیات عرب', 'داستان', 'رمان', 'قصه',
    'خاطرات', 'زندگی نامه', 'زندگینامه', 'شرح حال', 'سیره',
    'تراجم', 'نقد ادبی', 'دیوان', 'الأدب والمذكرات والسير',
    'ادب، یادداشتیں اور سوانح',
    'Literatura, memorias y biografías',
    'Ədəbiyyat, xatirələr və bioqrafiya',
    'Edebiyat, Anılar ve Biyografi',
  ]),
  _CategoryRule('books_and_reading', [
    'books and reading', 'bibliography', 'libraries', 'reading',
    'publishing', 'کتاب', 'کتابخوانی', 'کتاب شناسی', 'کتابشناسی',
    'کتابخانه', 'کتابداری', 'نشر', 'انتشارات', 'مطالعه',
    'فهرست نویسی', 'الكتب والقراءة', 'کتابیں اور مطالعہ',
    'Libros y lectura', 'Kitablar və mütaliə', 'Kitaplar ve Okuma',
  ]),
  _CategoryRule('family_and_society', [
    'family and society', 'family', 'society', 'social', 'sociology',
    'community', 'خانواده', 'اجتماع', 'اجتماعی', 'جامعه',
    'جامعه شناسی', 'روابط اجتماعی', 'زن', 'زنان', 'کودک',
    'کودکان', 'جوانان', 'سبک زندگی', 'آسیب اجتماعی',
    'مسائل اجتماعی', 'الأسرة والمجتمع', 'خاندان اور معاشرہ',
    'Familia y sociedad', 'Ailə və cəmiyyət', 'Aile ve Toplum',
  ]),
  _CategoryRule('islamic_education', [
    'islamic education', 'religious education', 'upbringing',
    'islamic upbringing', 'تربیت اسلامی', 'آموزش اسلامی',
    'تعلیم و تربیت', 'تعلیم', 'تربیت', 'اخلاق اسلامی', 'اخلاق',
    'معارف اسلامی', 'تبلیغ دینی', 'آموزش دینی',
    'التربية والتعليم الإسلامي', 'اسلامی تعلیم و تربیت',
    'Educación y formación islámica',
    'İslam təhsili və tərbiyəsi', 'İslami Eğitim ve Terbiye',
  ]),
  _CategoryRule('seminaries_universities', [
    'seminaries and universities', 'seminary', 'seminaries',
    'hawza', 'hawzah', 'university', 'universities', 'academic',
    'higher education', 'حوزه علمیه', 'حوزه های علمیه', 'حوزوی',
    'طلبه', 'طلاب', 'دانشگاه', 'دانشگاهی', 'دانشجو',
    'علوم حوزوی', 'علوم دانشگاهی', 'الحوزات والجامعات',
    'حوزات اور جامعات', 'Seminarios y universidades',
    'Hövzələr və universitetlər', 'Medreseler ve Üniversiteler',
  ]),
  _CategoryRule('science_and_technology', [
    'science and technology', 'science', 'technology',
    'natural sciences', 'mathematics', 'math', 'physics',
    'chemistry', 'biology', 'medicine', 'health', 'computer science',
    'information technology', 'engineering', 'environment',
    'ecology', 'artificial intelligence', 'علوم طبیعی',
    'علوم تجربی', 'ریاضیات', 'ریاضی', 'فیزیک', 'شیمی',
    'زیست شناسی', 'پزشکی', 'سلامت', 'بهداشت', 'علوم رایانه',
    'کامپیوتر', 'فناوری اطلاعات', 'مهندسی', 'فناوری',
    'تکنولوژی', 'محیط زیست', 'بوم شناسی', 'هوش مصنوعی', 'نجوم',
    'زمین شناسی', 'کشاورزی', 'العلوم والتكنولوجيا',
    'سائنس اور ٹیکنالوجی', 'Ciencia y tecnología',
    'Elm və texnologiya', 'Bilim ve Teknoloji',
  ]),
  _CategoryRule('law_and_human_rights', [
    'law and human rights', 'law', 'legal', 'human rights',
    'international relations', 'international law', 'civil rights',
    'political rights', 'diplomacy', 'criminal justice', 'حقوق',
    'حقوقی', 'حقوق بشر', 'حقوق بین الملل', 'روابط بین الملل',
    'دیپلماسی', 'عدالت کیفری', 'حقوق شهروندی', 'حقوق مدنی',
    'حقوق سیاسی', 'سازمان ملل', 'صلح و منازعه',
    'القانون وحقوق الإنسان', 'قانون اور انسانی حقوق',
    'Derecho, derechos humanos y relaciones internacionales',
    'Hüquq və insan hüquqları', 'Hukuk ve İnsan Hakları',
  ]),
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
    .replaceAll(RegExp(r'[.,:!?(){}"«»،؛؟]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .toLowerCase();

// Normalize category aliases once, not for every book during indexing.
final List<_CategoryRule> _normalizedRules = List<_CategoryRule>.unmodifiable(
  _rules.map(
    (rule) => _CategoryRule(
      rule.id,
      List<String>.unmodifiable(rule.aliases.map(_normalize)),
    ),
  ),
);

String _clean(String value) =>
    value.replaceAll(RegExp(r'^#+'), '').trim();

/// Splits bibliographic Subjects, not category assignments.
/// Slash is intentionally NOT a delimiter here.
List<String> _splitSubjects(String? raw) {
  if (raw == null || raw.trim().isEmpty) return const [];

  final parts = raw.split(RegExp(r'[,،;؛|،\n\r]+'));
  final result = <String>[];
  final seen = <String>{};

  for (final part in parts) {
    final value = _clean(part);
    final key = _normalize(value);
    if (value.isNotEmpty && seen.add(key)) {
      result.add(value);
    }
  }
  return result;
}

/// Splits the explicit subjectCategories field.
/// Each slash-separated label is an independent category.
List<String> _splitCategoryLabels(String? raw) {
  if (raw == null || raw.trim().isEmpty) return const [];

  final parts = raw.split('/');
  final result = <String>[];
  final seen = <String>{};

  for (final part in parts) {
    final value = _clean(part);
    final key = _normalize(value);
    if (value.isNotEmpty && seen.add(key)) {
      result.add(value);
    }
  }
  return result;
}

String? _categoryForSubject(String subject) {
  final normalized = _normalize(subject);
  if (normalized.isEmpty) return null;

  String? bestId;
  var bestLength = 0;

  for (final rule in _normalizedRules) {
    for (final phrase in rule.aliases) {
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

/// Resolves Excel category labels. Known labels map to the fixed taxonomy;
/// any genuinely new label becomes a stable dynamic category instead of
/// being discarded or silently moved to Other.
String _categoryIdForLabel(
  String label,
  Map<String, SubjectCategory> categoriesById,
) {
  final normalized = _normalize(label);
  final id = normalized.replaceAll(' ', '_');

  if (categoriesById.containsKey(id)) return id;

  for (final category in subjectCategories) {
    if (_normalize(category.title) == normalized ||
        _normalize(category.description) == normalized) {
      return category.id;
    }
  }

  final matchedId = _categoryForSubject(label);
  if (matchedId != null && categoriesById.containsKey(matchedId)) {
    return matchedId;
  }

  // Prefix avoids collisions with the 13 fixed category IDs.
  return 'custom:$normalized';
}

/// Registers a category path such as "خطبه‌ها > نماز جمعه".
/// Slash remains the separator between independent paths.
String _ensureCategoryPath(
  String rawPath,
  Map<String, SubjectCategory> categoriesById,
) {
  final parts = rawPath
      .split('>')
      .map((part) => _clean(part))
      .where((part) => part.isNotEmpty)
      .toList(growable: false);
  if (parts.isEmpty) return 'other';

  var parentId = _categoryIdForLabel(parts.first, categoriesById);
  if (!categoriesById.containsKey(parentId)) {
    categoriesById[parentId] = SubjectCategory(
      id: parentId,
      title: parts.first,
      description: 'Imported from Excel',
    );
  }

  for (var i = 1; i < parts.length; i++) {
    final label = parts[i];
    final id = '$parentId::${_normalize(label)}';
    if (!categoriesById.containsKey(id)) {
      categoriesById[id] = SubjectCategory(
        id: id,
        title: label,
        description: 'Imported from Excel',
        parentId: parentId,
      );
    }
    parentId = id;
  }
  return parentId;
}

List<String> _explicitCategoryIds(
  String? raw,
  Map<String, SubjectCategory> categoriesById,
) {
  final result = <String>[];
  for (final path in _splitCategoryLabels(raw)) {
    final id = _ensureCategoryPath(path, categoriesById);
    if (!result.contains(id)) result.add(id);
  }
  return result;
}

String _makeTag(String value) =>
    '#${_normalize(value).replaceAll(' ', '_')}';

SubjectIndex classifyBooks(List<Book> books) {
  final grouped = <String, Map<SubjectDefinition, List<Book>>>{};
  final categoriesById = <String, SubjectCategory>{
    for (final category in subjectCategories) category.id: category,
  };

  // Discover new category labels from the imported Excel field across all
  // books. The original 13 categories and Other remain unchanged.
  for (final book in books) {
    for (final path in _splitCategoryLabels(book.subjectCategories)) {
      _ensureCategoryPath(path, categoriesById);
    }
  }
  final categories = categoriesById.values.toList();

  for (final book in books) {
    // Subjects come only from the imported Excel Subjects column.
    // Persian titles and Keywords are never used to invent subjects.
    final importedSubjects = _splitSubjects(book.subjects);

    // Explicit Windows/Excel category assignments take priority.
    final hasExplicitCategoryField =
        book.subjectCategories != null &&
        book.subjectCategories!.trim().isNotEmpty;

    final explicitCategoryIds =
        _explicitCategoryIds(book.subjectCategories, categoriesById);

    for (final value in importedSubjects) {
      final inferredCategoryId = _categoryForSubject(value);

      // If explicit categories exist, assign the subject to every
      // recognized explicit category. Do not silently infer another one.
      // If no explicit category field exists, retain legacy inference.
      final categoryIds = hasExplicitCategoryField
          ? explicitCategoryIds
          : [inferredCategoryId ?? 'other'];

      for (final categoryId in categoryIds) {
        final category = categoriesById[categoryId]!;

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

        final related = group.putIfAbsent(
          definition,
          () => <Book>[],
        );

        if (!related.any((item) => item.id == book.id)) {
          related.add(book);
        }
      }
    }

    // Keywords remain separate. They are not used to classify subjects.
  }

  final ordered = <String, Map<SubjectDefinition, List<Book>>>{};

  for (final category in categories) {
    final group = grouped[category.id];

    if (group == null || group.isEmpty) continue;

    final entries = group.entries.toList()
      ..sort((a, b) => a.key.title.compareTo(b.key.title));

    ordered[category.id] = {
      for (final entry in entries)
        entry.key: List<Book>.unmodifiable(entry.value),
    };
  }

  return SubjectIndex(
    categories: List<SubjectCategory>.unmodifiable(categories),
    subjectsByCategory: ordered,
  );
}
