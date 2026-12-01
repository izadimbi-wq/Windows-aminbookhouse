
import '../models/book.dart';

class SubjectCategory {
  const SubjectCategory({
    required this.id,
    required this.title,
    required this.description,
  });

  final String id;
  final String title;
  final String description;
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
}

const List<SubjectCategory> subjectCategories = [
  SubjectCategory(
    id: 'principles',
    title: 'اصول دین',
    description: 'توحید، عدل، نبوت، امامت و معاد',
  ),
  SubjectCategory(
    id: 'branches',
    title: 'فروع دین',
    description: 'احکام، عبادات و مسائل شرعی',
  ),
  SubjectCategory(
    id: 'quran',
    title: 'علوم قرآنی و تفاسیر',
    description: 'قرآن، تفسیر و معارف قرآنی',
  ),
  SubjectCategory(
    id: 'hadith',
    title: 'حدیث و روایات',
    description: 'احادیث، روایات و منابع حدیثی',
  ),
  SubjectCategory(
    id: 'politics',
    title: 'سیاست و اقتصاد',
    description: 'سیاست، حکومت، اقتصاد و روابط بین‌الملل',
  ),
  SubjectCategory(
    id: 'culture',
    title: 'فرهنگ و اجتماع',
    description: 'فرهنگ، خانواده، جامعه، هنر و موسیقی',
  ),
  SubjectCategory(
    id: 'education',
    title: 'حوزه و دانشگاه',
    description: 'علوم حوزوی، دانشگاهی و پژوهشی',
  ),
  SubjectCategory(
    id: 'literature',
    title: 'شعر و ادبیات',
    description: 'شعر، ادبیات، داستان و نقد ادبی',
  ),
  SubjectCategory(
    id: 'other',
    title: 'سایر موضوعات تخصصی',
    description: 'موضوعات تخصصی خارج از دسته‌های اصلی',
  ),
];

class _SubjectRule {
  const _SubjectRule({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.keywords,
    this.tags = const [],
  });

  final String id;
  final String categoryId;
  final String title;
  final List<String> keywords;
  final List<String> tags;
}

const List<_SubjectRule> _rules = [
  // اصول دین
  _SubjectRule(
    id: 'tawhid',
    categoryId: 'principles',
    title: 'توحید',
    keywords: ['توحید', 'خداشناسی', 'یگانگی خدا', 'اسماء الهی'],
  ),
  _SubjectRule(
    id: 'divine-justice',
    categoryId: 'principles',
    title: 'عدل',
    keywords: ['عدل الهی', 'عدالت الهی', 'عدالت'],
  ),
  _SubjectRule(
    id: 'prophethood',
    categoryId: 'principles',
    title: 'نبوت',
    keywords: ['نبوت', 'پیامبر', 'پیامبران', 'رسالت'],
  ),
  _SubjectRule(
    id: 'imamate',
    categoryId: 'principles',
    title: 'امامت',
    keywords: ['امامت', 'امام', 'ولایت', 'اهل بیت', 'اهلبیت'],
  ),
  _SubjectRule(
    id: 'resurrection',
    categoryId: 'principles',
    title: 'معاد',
    keywords: ['معاد', 'قیامت', 'رستاخیز', 'برزخ'],
  ),

  // فروع دین
  _SubjectRule(
    id: 'religious-rulings',
    categoryId: 'branches',
    title: 'احکام',
    keywords: ['احکام', 'حکم شرعی', 'مسائل شرعی', 'فقه'],
  ),
  _SubjectRule(
    id: 'fatwas',
    categoryId: 'branches',
    title: 'فتواها',
    keywords: ['فتوا', 'فتاوا'],
  ),
  _SubjectRule(
    id: 'inquiries',
    categoryId: 'branches',
    title: 'استفتائات',
    keywords: ['استفتاء', 'استفتائات', 'پرسش شرعی'],
  ),
  _SubjectRule(
    id: 'prayer',
    categoryId: 'branches',
    title: 'نماز',
    keywords: ['نماز', 'نمازگزار', 'نماز جماعت', 'نماز جمعه'],
  ),
  _SubjectRule(
    id: 'fasting',
    categoryId: 'branches',
    title: 'روزه',
    keywords: ['روزه', 'روزه داری', 'روزه‌داری', 'ماه رمضان'],
  ),
  _SubjectRule(
    id: 'hajj',
    categoryId: 'branches',
    title: 'حج',
    keywords: ['حج', 'حجاج', 'حج تمتع', 'عمره'],
  ),
  _SubjectRule(
    id: 'jihad',
    categoryId: 'branches',
    title: 'جهاد',
    keywords: ['جهاد', 'جهاد تبیین'],
  ),
  _SubjectRule(
    id: 'khums',
    categoryId: 'branches',
    title: 'خمس',
    keywords: ['خمس'],
  ),
  _SubjectRule(
    id: 'zakat',
    categoryId: 'branches',
    title: 'زکات',
    keywords: ['زکات'],
  ),
  _SubjectRule(
    id: 'religious-obligations',
    categoryId: 'branches',
    title: 'امر به معروف و نهی از منکر',
    keywords: ['امر به معروف', 'نهی از منکر'],
  ),

  // علوم قرآنی و تفاسیر
  _SubjectRule(
    id: 'quran',
    categoryId: 'quran',
    title: 'قرآن کریم',
    keywords: ['قرآن', 'قرآنی', 'قرآن کریم'],
  ),
  _SubjectRule(
    id: 'quran-exegesis',
    categoryId: 'quran',
    title: 'تفسیر قرآن',
    keywords: ['تفسیر', 'تفسیر قرآن'],
  ),
  _SubjectRule(
    id: 'quran-sciences',
    categoryId: 'quran',
    title: 'علوم قرآنی',
    keywords: ['علوم قرآنی', 'علوم قرآن', 'مفاهیم قرآن'],
  ),
  _SubjectRule(
    id: 'quran-reflection',
    categoryId: 'quran',
    title: 'تدبر در قرآن',
    keywords: ['تدبر در قرآن', 'معارف قرآنی'],
  ),

  // حدیث و روایات
  _SubjectRule(
    id: 'hadith',
    categoryId: 'hadith',
    title: 'حدیث و روایات',
    keywords: ['حدیث', 'احادیث', 'روایت', 'روایات'],
  ),
  _SubjectRule(
    id: 'nahj-al-balagha',
    categoryId: 'hadith',
    title: 'نهج‌البلاغه',
    keywords: ['نهج البلاغه', 'نهج‌البلاغه'],
  ),
  _SubjectRule(
    id: 'sahifa-sajjadiya',
    categoryId: 'hadith',
    title: 'صحیفه سجادیه',
    keywords: ['صحیفه سجادیه'],
  ),
  _SubjectRule(
    id: 'hadith-sciences',
    categoryId: 'hadith',
    title: 'علوم حدیث',
    keywords: ['علم رجال', 'درایه', 'علوم حدیث'],
  ),

  // سیاست و اقتصاد
  _SubjectRule(
    id: 'politics',
    categoryId: 'politics',
    title: 'سیاست',
    keywords: ['سیاست', 'سیاسی', 'اندیشه سیاسی'],
  ),
  _SubjectRule(
    id: 'government',
    categoryId: 'politics',
    title: 'حکومت و حکمرانی',
    keywords: ['حکومت', 'حکمرانی', 'نظام سیاسی', 'حاکمیت'],
  ),
  _SubjectRule(
    id: 'revolution',
    categoryId: 'politics',
    title: 'انقلاب اسلامی',
    keywords: ['انقلاب', 'انقلاب اسلامی', 'بیداری اسلامی'],
  ),
  _SubjectRule(
    id: 'international-relations',
    categoryId: 'politics',
    title: 'روابط بین‌الملل',
    keywords: ['روابط بین الملل', 'بین الملل', 'سیاست خارجی'],
  ),
  _SubjectRule(
    id: 'palestine',
    categoryId: 'politics',
    title: 'فلسطین و مقاومت',
    keywords: ['فلسطین', 'قدس', 'صهیونیسم', 'مقاومت', 'طوفان الاقصی'],
    tags: ['فلسطین', 'قدس', 'مقاومت'],
  ),
  _SubjectRule(
    id: 'economics',
    categoryId: 'politics',
    title: 'اقتصاد',
    keywords: ['اقتصاد', 'اقتصادی', 'اقتصاد اسلامی'],
  ),

  // فرهنگ و اجتماع
  _SubjectRule(
    id: 'culture',
    categoryId: 'culture',
    title: 'فرهنگ',
    keywords: ['فرهنگ', 'فرهنگی', 'تهاجم فرهنگی'],
  ),
  _SubjectRule(
    id: 'society',
    categoryId: 'culture',
    title: 'مسائل اجتماعی',
    keywords: ['اجتماع', 'اجتماعی', 'جامعه', 'جامعه شناسی'],
  ),
  _SubjectRule(
    id: 'family',
    categoryId: 'culture',
    title: 'خانواده',
    keywords: ['خانواده', 'همسر', 'والدین'],
  ),
  _SubjectRule(
    id: 'women',
    categoryId: 'culture',
    title: 'زن و خانواده',
    keywords: ['زن', 'زنان', 'حقوق زن', 'حجاب'],
  ),
  _SubjectRule(
    id: 'youth',
    categoryId: 'culture',
    title: 'جوانان',
    keywords: ['جوان', 'جوانان', 'نسل جوان'],
  ),
  _SubjectRule(
    id: 'education-upbringing',
    categoryId: 'culture',
    title: 'تربیت و سبک زندگی',
    keywords: ['تربیت', 'سبک زندگی', 'اخلاق اجتماعی'],
  ),
  _SubjectRule(
    id: 'civilization',
    categoryId: 'culture',
    title: 'تمدن و تاریخ',
    keywords: ['تمدن', 'تاریخ', 'تاریخی'],
  ),

  // هنر؛ زیرشاخه فرهنگ و اجتماع
  _SubjectRule(
    id: 'arts',
    categoryId: 'culture',
    title: 'هنر',
    keywords: ['هنر', 'هنری', 'هنرمند', 'هنر اسلامی'],
  ),
  _SubjectRule(
    id: 'visual-arts',
    categoryId: 'culture',
    title: 'هنرهای تجسمی',
    keywords: ['هنرهای تجسمی', 'تجسمی'],
  ),
  _SubjectRule(
    id: 'painting',
    categoryId: 'culture',
    title: 'نقاشی و نگارگری',
    keywords: ['نقاشی', 'نگارگری', 'مینیاتور'],
  ),
  _SubjectRule(
    id: 'architecture',
    categoryId: 'culture',
    title: 'معماری و شهرسازی',
    keywords: ['معماری', 'شهرسازی', 'معماری اسلامی'],
  ),
  _SubjectRule(
    id: 'calligraphy',
    categoryId: 'culture',
    title: 'خوشنویسی',
    keywords: ['خوشنویسی', 'خطاطی'],
  ),
  _SubjectRule(
    id: 'photography',
    categoryId: 'culture',
    title: 'عکاسی',
    keywords: ['عکاسی', 'عکس'],
  ),
  _SubjectRule(
    id: 'cinema-theater',
    categoryId: 'culture',
    title: 'سینما و تئاتر',
    keywords: ['سینما', 'فیلم', 'تئاتر'],
  ),
  _SubjectRule(
    id: 'performing-arts',
    categoryId: 'culture',
    title: 'هنرهای نمایشی',
    keywords: ['هنرهای نمایشی', 'نمایش عروسکی'],
  ),
  _SubjectRule(
    id: 'crafts',
    categoryId: 'culture',
    title: 'صنایع دستی',
    keywords: ['صنایع دستی', 'هنرهای دستی'],
  ),

  // موسیقی؛ زیرشاخه فرهنگ و اجتماع
  _SubjectRule(
    id: 'music',
    categoryId: 'culture',
    title: 'موسیقی',
    keywords: ['موسیقی', 'موزیک', 'موسیقایی'],
  ),
  _SubjectRule(
    id: 'traditional-music',
    categoryId: 'culture',
    title: 'موسیقی سنتی و ایرانی',
    keywords: ['موسیقی سنتی', 'موسیقی ایرانی', 'موسیقی اصیل'],
  ),
  _SubjectRule(
    id: 'religious-music',
    categoryId: 'culture',
    title: 'موسیقی مذهبی و آیینی',
    keywords: ['موسیقی مذهبی', 'موسیقی آیینی', 'سرود مذهبی'],
  ),
  _SubjectRule(
    id: 'world-music',
    categoryId: 'culture',
    title: 'موسیقی ملل',
    keywords: ['موسیقی ملل', 'موسیقی جهان'],
  ),
  _SubjectRule(
    id: 'music-theory',
    categoryId: 'culture',
    title: 'آموزش و نظریه موسیقی',
    keywords: ['آموزش موسیقی', 'نظریه موسیقی', 'موسیقی شناسی'],
  ),
  _SubjectRule(
    id: 'instruments-vocals',
    categoryId: 'culture',
    title: 'سازها و آواز',
    keywords: ['ساز', 'آواز', 'سازشناسی', 'خوانندگی'],
  ),

  // حوزه و دانشگاه
  _SubjectRule(
    id: 'seminary',
    categoryId: 'education',
    title: 'حوزه‌های علمیه',
    keywords: ['حوزه', 'حوزوی', 'طلبه', 'طلاب'],
  ),
  _SubjectRule(
    id: 'university',
    categoryId: 'education',
    title: 'دانشگاه',
    keywords: ['دانشگاه', 'دانشجو', 'دانشگاهی'],
  ),
  _SubjectRule(
    id: 'philosophy',
    categoryId: 'education',
    title: 'فلسفه و کلام',
    keywords: ['فلسفه', 'کلام اسلامی', 'فلسفی'],
  ),
  _SubjectRule(
    id: 'research',
    categoryId: 'education',
    title: 'آموزش و پژوهش',
    keywords: ['آموزش', 'پژوهش', 'تحقیق', 'علم و دانش'],
  ),
  _SubjectRule(
    id: 'humanities',
    categoryId: 'education',
    title: 'علوم انسانی',
    keywords: ['علوم انسانی', 'روان شناسی', 'منطق'],
  ),

  // شعر و ادبیات
  _SubjectRule(
    id: 'poetry',
    categoryId: 'literature',
    title: 'شعر',
    keywords: ['شعر', 'شاعر', 'دیوان'],
  ),
  _SubjectRule(
    id: 'persian-literature',
    categoryId: 'literature',
    title: 'ادبیات فارسی',
    keywords: ['ادبیات فارسی', 'ادبیات ایران'],
  ),
  _SubjectRule(
    id: 'arabic-literature',
    categoryId: 'literature',
    title: 'ادبیات عرب',
    keywords: ['ادبیات عرب', 'ادبیات عربی'],
  ),
  _SubjectRule(
    id: 'fiction',
    categoryId: 'literature',
    title: 'داستان و ادبیات داستانی',
    keywords: ['داستان', 'رمان', 'قصه'],
  ),
  _SubjectRule(
    id: 'literary-criticism',
    categoryId: 'literature',
    title: 'نقد ادبی و ترجمه',
    keywords: ['نقد ادبی', 'ترجمه ادبی', 'ادبیات'],
  ),
];

String _normalize(String value) {
  return value
      .replaceAll('ي', 'ی')
      .replaceAll('ك', 'ک')
      .replaceAll('ۀ', 'ه')
      .replaceAll('ة', 'ه')
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
      .replaceAll(RegExp(r'[\u200c\u200f\u202a-\u202e]'), ' ')
      .replaceAll(RegExp(r'[ـ،؛؟!.,:(){}\[\]«»"“”؛٬]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .toLowerCase();
}

bool _containsPhrase(String normalizedTitle, String keyword) {
  final normalizedKeyword = _normalize(keyword);

  if (normalizedKeyword.isEmpty) return false;

  final paddedTitle = ' $normalizedTitle ';
  final paddedKeyword = ' $normalizedKeyword ';

  return paddedTitle.contains(paddedKeyword);
}

List<_SubjectRule> _matchingRules(String persianTitle) {
  final normalizedTitle = _normalize(persianTitle);

  if (normalizedTitle.isEmpty) return const [];

  return _rules.where((rule) {
    return rule.keywords.any(
      (keyword) => _containsPhrase(normalizedTitle, keyword),
    );
  }).toList(growable: false);
}

List<String> _makeTags(_SubjectRule rule) {
  final values = <String>[
    rule.title,
    ...rule.tags,
  ];

  final result = <String>[];

  for (final value in values) {
    final normalized = _normalize(value);
    if (normalized.isEmpty) continue;

    final tag = '#${normalized.replaceAll(' ', '_')}';

    if (!result.contains(tag)) {
      result.add(tag);
    }
  }

  return List<String>.unmodifiable(result);
}

/// Extracts subjects and related hashtags from each book's Persian title.
///
/// Every book edition is classified independently.
/// Books sharing a Persian title are never merged.
/// Books without a reliable title match are not assigned an invented subject.
SubjectIndex classifyBooks(List<Book> books) {
  final grouped = <String, Map<SubjectDefinition, List<Book>>>{};

  for (final book in books) {
    final persianTitle = book.persianTitle?.trim() ?? '';

    if (persianTitle.isEmpty) continue;

    final matchedRules = _matchingRules(persianTitle);

    for (final rule in matchedRules) {
      final category = subjectCategories.firstWhere(
        (item) => item.id == rule.categoryId,
      );

      final definition = SubjectDefinition(
        id: '${rule.categoryId}:${rule.id}',
        categoryId: rule.categoryId,
        categoryTitle: category.title,
        title: rule.title,
        tags: _makeTags(rule),
        keywords: rule.keywords,
      );

      final categorySubjects = grouped.putIfAbsent(
        rule.categoryId,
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
