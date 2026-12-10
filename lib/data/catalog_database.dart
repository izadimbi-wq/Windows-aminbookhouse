import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/book.dart';
import '../services/pdf_source.dart';
import 'translations/german_memoir_summary.dart';
import 'translations/arabic_memoir_summary.dart';
import 'translations/azerbaijani_memoir_summary.dart';
import 'translations/bengali_memoir_summary.dart';
import 'translations/bosnian_memoir_summary.dart';
import 'translations/chinese_memoir_summary.dart';
import 'translations/french_memoir_summary.dart';
import 'translations/greek_memoir_summary.dart';
import 'translations/hausa_memoir_summary.dart';
import 'translations/italian_memoir_summary.dart';
import 'translations/kazakh_memoir_summary.dart';
import 'translations/kurdish_sorani_memoir_summary.dart';
import 'translations/malay_memoir_summary.dart';
import 'translations/pashto_memoir_summary.dart';
import 'translations/russian_memoir_summary.dart';
import 'translations/spanish_memoir_summary.dart';
import 'translations/Swedish_memoir_summary.dart';
import 'translations/swahili_memoir_summary.dart';
import 'translations/thai_memoir_summary.dart';
import 'translations/urdu_memoir_summary.dart';

class CatalogDatabase {
  CatalogDatabase._();

  static final CatalogDatabase instance = CatalogDatabase._();
  static const _databaseName = 'aminbookhouse_catalog.db';
  static const _databaseVersion = 14;

  static const String _bengaliEditionId = 'bn-edition-769e13e5c29f';
  static const String _bengaliAudiobook =
      'lib/Audiobook/06-KhooneDel-Bangali_64.mp3';

  static const Map<String, String> _languagePrefixes = {
    'ar': 'AR',
    'en': 'EN',
    'fa': 'FA',
    'ur': 'UR',
    'tr': 'TR',
    'kk': 'KK',
    'ha': 'HA',
    'sw': 'SW',
    'ps': 'PS',
    'ku': 'KU',
    'ku-sor': 'KS',
    'sq': 'SQ',
    'de': 'DE',
    'es': 'ES',
    'it': 'IT',
    'sv': 'SV',
    'ms': 'MS',
    'bn': 'BN',
    'bs': 'BS',
    'az': 'AZ',
    'th': 'TH',
    'zh': 'ZH',
    'ru': 'RU',
    'fr': 'FR',
    'hi': 'HI',
    'pt': 'PT',
    'el': 'EL',
    'arm': 'ARM',
  };

  static const String _turkishMemoirSummary = '''
Bu eser, Ayetullah Seyyid Ali Hamenei'nin birinci tekil şahıs anlatımıyla kaleme alınmış, on beş bölümden oluşan hatıra ve belgesel nitelikli bir kitaptır. Yazar, kendi hayatından kesitleri, tanıklıklarını ve yaşadığı tarihî olayları samimi ve doğrudan bir anlatımla aktarır. Her bölüm, ele aldığı dönemi ve olayları yansıtan alt başlıklara ayrılmıştır.

Birinci Bölüm: O Günler (İkinci Kattaki Hücre - Çarşı Camii'nin İmamı - Necef Lehçesi - Katı Öğretmen - O Unutulmaz Gün - Kur'an Eğitimi - Dinî Kıyafet - Peki Siz Neden, Seyyid?! - Söylenti Savaşları)

İkinci Bölüm: Üstatların Huzurunda (Havza Eğitiminin Merhaleleri ve Medreseler - Aynı Zamanda Üstadım Olan Babam - İlgi Alanlarım)

Üçüncü Bölüm: Dicle Kıyısında (Arapçaya Duyulan İlgi - Fasih ve Günlük Dil - Arapçadan Çeviri - Arap Edebiyatını Öğrenmek - Ebu Ziyye - Şair Cevahiri)

Dördüncü Bölüm: İlk Kıvılcım (Dünyanın Öncüsü - Nevvab'la Görüşme Özlemi - Sönmeyen Bir Alev - Allah Resulü'nün Evlatlarına Böyle mi Davranılır?! - İlk Siyasi Girişim - Değişim Düşüncesi - Mücadele ve Bilinçlendirme Yolu)

Beşinci Bölüm: Devrim Yanardağı (Hacı Ağa Ruhullah - Devrim Nasıl Başladı? - Bu Yıl Bayram Yapmayacağız - İmam'ın Muharrem Ayı İçin Planı)

Altıncı Bölüm: Güneşin Gölgesinde (Hareketin İlk Günleri - Teşkilat Sorumlulukları - Şah Rejiminin Hapishaneleri)

Yedinci Bölüm: Gözyaşlarının Destanı (Rejim Aleyhindeki İfşaatlar - Alam Kalesi - Siyasi Ağlayış - İlk Gözaltı Deneyimim - Kışla Hapishanesi - Şeyh! Sakalını mı Kestiler?! - Oğlum, Seninle Gurur Duyuyorum)

Sekizinci Bölüm: Kızıl Kale (Teşkilat Faaliyetleri - Zahidan Yolundaki Duraklar - İşbirlikçi Şeyh - Haşim'in Annesi ve Kasım'ın Annesi - Saray Uleması - Beni Neyle Korkutmaya Çalışıyorsun?! - SAVAK'la İlk Deneyimim - İlk Uçak Yolculuğum - Şiir Gemisi - Saltanatabad Kışlası - O Karlı Gün - Başçavuş Zamani - SAVAK'ın Elindeki Arap Tutuklular - Hapishanede Ramazan Meclisleri - Saf Bir Mahkûm - Başçavuş Sakı - Tanınmış Mahkûmlar - Seyyid, Deden Bizim Yanımızda - Hapisten Sonra İmam'la Görüşme)

Dokuzuncu Bölüm: Beyaz Saray (Çifte Yenilgi - Belirli Bir Amaca Yönelik Kitap - Takip Altındasın - Takipten Gözaltına - Askerî Mahkûmlar - Hapishanede Hüseyni Vaazı - Oğlum Beni Tanımadı - Tamamlanmamış Notlar)

Onuncu Bölüm: Eskimiş Halı (Filistin'in Sesi - Dirençli Eşime Duyduğum Takdir - Evinin Eşyalarla Dolu Olduğunu Sanmıştım! - Kilimden Daha Ucuz Bir Halı - İmam Hasan'ın Barışı Üzerine Kitap)

On Birinci Bölüm: Askerî Mahkeme (Aslan Gibi Bir Anne - Sorgu Odasında - Zıt Duygular - Dedenin Hatırı İçin Seni Öldüreceğim - Maqut - Askerî Mahkemedeki Savunmam - Yakın Bir Dostun Şaşırtıcı Davranışı - Âlimlerin Tutumu ve Mücadelesi - Temyiz Mahkemesi)

On İkinci Bölüm: 14 Numaralı Hücre (Şifre - Teşkilatın Ortaya Çıkarılması - Notlarımın ve Yazılarımın Yağmalanması - Meşhed'deki Siyasi Mahkûmlar - Mahkûmların Moralini Yükseltmek - Gözlük Yasak! - İşkence Yatağında - En Sevdiğim Hücre! - Dünün Gardiyanı, Bugünün Mahkûmu - Kur'an'a Böyle Ulaştım - Kıskanç Şeyh - Öğrencilerime İşkence Ettiler - 2500. Yıl Kutlamaları)

On Üçüncü Bölüm: Şifreli Kod (Cami İmamlığı - Dersler ve Konuşmalar - Mazenderan'a Yolculuk - Keşke Gençlerin Davetini Kabul Etseydim - Trenle Tahran'a Nakil - Ortak Komite Hapishanesinde - İşkence Görenlerin İnlemeleri - Anne - Mors Alfabesi - Zeki Bir Mahkûm - Kötü Niyetli Bir Mahkûm - Senin Gibisini Hiç Görmedim! - Bir Işık Hüzmesi - Şaşırtıcı Bir Rüya - Meşhedli Humeyni! - Benim ve Hücre Arkadaşımın Rüyası - Sen Yusuf Olacaksın! - İslam'ın İzzeti - Artık Özgürsün!)

On Dördüncü Bölüm: Sürgünde Sel (Hacı Ağa Mustafa Humeyni'nin Vefatı - Kartal! Kartal! Yakaladık! - Hapishane Değil, Sürgün - Ağa, Benim İçin İstihare Yapın! - Allah'a Yöneliş - Dostlarla Yeniden Buluşma - Ehlisünnet Mensuplarıyla Tanışma ve İş Birliği - Peygamber'in Doğumunun Birlik Sembolü Oluşu - Sel ve İmam Hüseyin'in Toprağı - Yardım Merkezi - Sürgündekilerin Halk Arasındaki Sevgisi)

On Beşinci Bölüm: Zorluktan Sonra Zafer (Arabam - Yeni Sürgün Yerine Doğru - Kahvehanede Namaz - Ciroft - Sürgündekilerin En Yaşlısı - Devrime Dair İlk Haberler - Sürgünün Sona Ermesi)

Konular: Siyaset Bilimi ve Uluslararası İlişkiler; Çağdaş İran Tarihi
Yazar: Seyyid Ali Hamenei
Derleyen: Muhammed Ali Azerşeb
''';

  static const String _englishMemoirSummary = '''
The book consists of fifteen chapters and is narrated in the first person, from the perspective of Ayatollah Khamenei. It is memoir-based and documentary in nature, which gives it an added depth and appeal. Each chapter is divided into sections with titles that provide an insight into its contents.

Chapter One: Those Days (The Room on the Second Floor - Leading Prayers at the Bazaar Mosque - The Najafi Accent - The Strict Teacher - That Brilliant Day - Learning the Quran - Clerical Attire - Why You Too, Sayyid?! - The War of Rumors)

Chapter Two: In the Presence of the Masters (Seminaries and the Stages of Religious Education - A Father Who Was a Teacher - My Personal Interests)

Chapter Three: The Banks of the Tigris (An Interest in the Arabic Language - Classical and Colloquial Expression - Translation from Arabic - Learning Arabic Literature - Abu Dhiyya - Al-Jawahiri, the Poet)

Chapter Four: The First Spark (The Vanguard of the World - The Eagerness to Meet Navvab - A Burning Flame - Is This How They Treat the Descendants of the Messenger of God? - The First Political Action - The Idea of Bringing About Change - The Path of Struggle and the Path of Raising Awareness)

Chapter Five: The Volcano of the Revolution (Hajj Agha Ruhollah - How the Revolution Began - There Will Be No Celebration This Year - The Imam's Plan for the Month of Muharram)

Chapter Six: The Shadow of the Sun (The Early Days of the Movement - Organizational Responsibilities - The Prisons of the Shah's Regime)

Chapter Seven: The Epic of Tears (Exposing the Regime - Alam's Fortress - Political Weeping - My First Experience of Arrest - The Military Garrison Prison - Sheikh! Have They Shaved Your Beard?! - My Son, I Am Proud of You)

Chapter Eight: The Red Fortress (Organizational Activities - The Stops Along the Road to Zahedan - The Mercenary Sheikh - Hashem's Mother and Qasem's Mother - Court Clerics - What Are You Trying to Frighten Me With? - My First Encounter with SAVAK - My First Airplane Journey - The Vessel of Poetry - The Sultanatabad Garrison - That Snowy Day - Sergeant Zamani - Arab Prisoners in SAVAK Custody - Ramadan Gatherings in Prison - A Naive Prisoner - Sergeant Saqi - Famous Prisoners - Sayyid, Your Grandfather Is with Us - Meeting the Imam After Prison)

Chapter Nine: The White Palace (A Double Defeat - A Purposeful Book - You Are Under Surveillance - Pursuit Leading to Arrest - Military Prisoners - A Husayni Sermon in Prison - My Son Did Not Recognize Me - Unfinished Notes)

Chapter Ten: The Worn-Out Carpet (The Voice of Palestine - Appreciation for a Resilient Wife - I Thought Your House Was Full of Furniture! - A Rug Cheaper Than a Kilim - The Book Peace with Imam Hassan, Peace Be Upon Him)

Chapter Eleven: The Military Court (A Mother as Brave as a Lion - In the Interrogation Room - Conflicting Affections - I Swear by Your Grandfather, I Will Kill You - Maqut - My Defense at the Military Court - The Strange Conduct of a Close Friend - The Positions and Struggle of the Clergy - The Court of Appeal)

Chapter Twelve: Cell Number 14 (The Code Name - The Organization Was Exposed - My Notes and Writings Were Plundered - Political Prisoners in Mashhad - Raising the Prisoners' Morale - No Glasses Allowed! - On the Torture Bed - My Favorite Cell! - Yesterday's Prison Guard, Today's Prisoner - How I Obtained a Copy of the Quran - The Jealous Sheikh - My Students Were Tortured - The 2,500th Anniversary Celebrations)

Chapter Thirteen: The Secret Code (Leading Prayers at the Mosque - Teaching and Public Speaking - A Journey to Mazandaran - I Wish I Had Accepted the Young People's Invitations - Transfer to Tehran by Train - In the Joint Committee Prison - The Groans of Those Tortured - Mother - Morse Code - An Intelligent Prisoner - A Vile Prisoner - I Have Never Met Anyone Like You! - A Ray of Light - The Astonishing Dream - Khomeini of Mashhad! - My Dream and My Cellmate's Dream - You Will Become Joseph! - The Dignity of Islam - You Are Free!)

Chapter Fourteen: The Flood in Exile (The Death of Hajj Agha Mostafa Khomeini - Eagle... Eagle... We've Got Him! - Exile, Not Imprisonment - Please Perform an Istikhara for Me, Agha! - Turning Away from All but God - Reuniting with Friends - Building Relations and Cooperation with Sunni Muslims - The Prophet's Birthday, Peace and Blessings Be Upon Him and His Family, A Symbol of Our Unity - The Flood and the Soil of Imam Hussein, Peace Be Upon Him - The Relief Center - The Popularity of the Exiles Among the People)

Chapter Fifteen: Victory After Hardship (My Car - On the Way to the New Place of Exile - Praying in a Coffeehouse - Jiroft - The Elder of the Exiles - The First News of the Revolution - Release from Exile)

Subject Areas: Political Science and International Relations; Contemporary Iranian History
Author: Sayyid Ali Khamenei
Compiler: Mohammad Ali Azarshab
''';

  Database? _database;
  Future<Database>? _databaseFuture;

  Future<Database> get database {
    if (_database != null) return Future.value(_database!);
    return _databaseFuture ??= _openDatabase();
  }

  Future<Database> _openDatabase() async {
    Database? openedDatabase;
    try {
      final directory = await getDatabasesPath();
      openedDatabase = await openDatabase(
        p.join(directory, _databaseName),
        version: _databaseVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _createSchema,
        onUpgrade: (db, oldVersion, newVersion) async {
          await _createSchema(db, newVersion);
          await _migrateCatalogIdsToFourDigits(db);
        },
        // Repair missing columns in databases that were already created.
        // This does not renumber or replace either ID.
        onOpen: (db) async {
          await _ensureEditionColumns(db);
        },
      );
      await _seedCatalog(openedDatabase);
      _database = openedDatabase;
      return openedDatabase;
    } catch (_) {
      if (openedDatabase != null) await openedDatabase.close();
      _databaseFuture = null;
      rethrow;
    }
  }

  Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS languages (
        code TEXT PRIMARY KEY,
        name TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS works (
        id TEXT PRIMARY KEY,
        persian_title TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS editions (
        id TEXT PRIMARY KEY,
        catalog_id TEXT UNIQUE,
        work_id TEXT NOT NULL,
        language_code TEXT NOT NULL,
        title TEXT NOT NULL,
        translator TEXT,
        author TEXT,
        editor TEXT,
        publisher TEXT,
        publication_place TEXT,
        publication_year INTEGER,
        page_count INTEGER,
        source_page INTEGER,
        pdf_asset_path TEXT,
        pdf_remote_id TEXT,
        cover_image_path TEXT,
        summary_text TEXT,
        subjects TEXT,
        hashtags TEXT,
        audiobook_asset_path TEXT,
        FOREIGN KEY(work_id) REFERENCES works(id),
        FOREIGN KEY(language_code) REFERENCES languages(code)
      )
    ''');

    await _ensureEditionColumns(db);

    await db.execute(
      'CREATE INDEX IF NOT EXISTS editions_work_idx ON editions(work_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS editions_language_idx ON editions(language_code)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS editions_title_idx ON editions(title)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS editions_id_idx ON editions(id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS editions_publisher_idx ON editions(publisher)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS editions_author_idx ON editions(author)',
    );
    await db.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS editions_catalog_id_idx ON editions(catalog_id)',
    );
  }
  Future<void> _ensureEditionColumns(DatabaseExecutor db) async {
    final info = await db.rawQuery('PRAGMA table_info(editions)');
    final existing = info.map((row) => row['name'] as String).toSet();
    const columns = <String, String>{
      'catalog_id': 'TEXT',
      'cover_image_path': 'TEXT',
      'summary_text': 'TEXT',
      'author': 'TEXT',
      'editor': 'TEXT',
      'subjects': 'TEXT',
      'hashtags': 'TEXT',
      'audiobook_asset_path': 'TEXT',
    };

    for (final entry in columns.entries) {
      if (existing.contains(entry.key)) continue;
      await db.execute(
        'ALTER TABLE editions ADD COLUMN ${entry.key} ${entry.value}',
      );
    }
  }

  String _catalogId(String languageCode, int number) {
    final prefix = _languagePrefixes[languageCode];
    if (prefix == null) {
      throw StateError(
        'No catalog ID prefix configured for language: $languageCode',
      );
    }
    if (number < 1 || number > 9999) {
      throw StateError(
        'Catalog ID sequence is out of range for $languageCode: $number',
      );
    }
    return '$prefix${number.toString().padLeft(4, '0')}';
  }

  Future<void> _migrateCatalogIdsToFourDigits(DatabaseExecutor db) async {
    final rows = await db.query(
      'editions',
      columns: ['id', 'language_code', 'catalog_id'],
      where: 'catalog_id IS NOT NULL',
      orderBy: 'language_code ASC, catalog_id ASC, id ASC',
    );

    final parsedRows = <({String id, String languageCode, int number})>[];
    final maximumByLanguage = <String, int>{};

    for (final row in rows) {
      final internalId = row['id'] as String;
      final languageCode = row['language_code'] as String;
      final current = (row['catalog_id'] as String?)?.trim();
      if (current == null || current.isEmpty) continue;

      final prefix = _languagePrefixes[languageCode];
      if (prefix == null) {
        throw StateError(
          'No catalog ID prefix configured for language: $languageCode',
        );
      }

      final match = RegExp(
        '^${RegExp.escape(prefix)}(\\d{1,4})\$',
      ).firstMatch(current);
      if (match == null) {
        throw StateError(
          'Invalid catalog ID "$current" for language $languageCode. '
          'Expected $prefix followed by one to four digits.',
        );
      }

      final number = int.parse(match.group(1)!);
      if (number < 1 || number > 9999) {
        throw StateError('Catalog ID number is out of range: $current');
      }
      parsedRows.add((
        id: internalId,
        languageCode: languageCode,
        number: number,
      ));
      final previousMaximum = maximumByLanguage[languageCode] ?? 0;
      if (number > previousMaximum) maximumByLanguage[languageCode] = number;
    }

    final assignedNumbers = <String, Set<int>>{};
    final nextNumbers = Map<String, int>.from(maximumByLanguage);
    final updates = <MapEntry<String, String>>[];

    for (final row in parsedRows) {
      final used = assignedNumbers.putIfAbsent(
        row.languageCode,
        () => <int>{},
      );
      var number = row.number;
      if (used.contains(number)) {
        number = (nextNumbers[row.languageCode] ?? 0) + 1;
        while (used.contains(number)) {
          number++;
        }
        if (number > 9999) {
          throw StateError(
            'No four-digit catalog ID remains for ${row.languageCode}.',
          );
        }
        nextNumbers[row.languageCode] = number;
      }
      used.add(number);
      updates.add(MapEntry(row.id, _catalogId(row.languageCode, number)));
    }

    if (updates.isEmpty) return;
    await db.update(
      'editions',
      {'catalog_id': null},
      where: 'catalog_id IS NOT NULL',
    );
    for (final update in updates) {
      await db.update(
        'editions',
        {'catalog_id': update.value},
        where: 'id = ?',
        whereArgs: [update.key],
      );
    }
  }

  Future<void> _assignMissingCatalogIds(Transaction txn) async {
    final rows = await txn.query(
      'editions',
      columns: ['id', 'language_code', 'catalog_id'],
      orderBy: 'language_code ASC, id ASC',
    );
    final nextNumbers = <String, int>{};

    for (final row in rows) {
      final languageCode = row['language_code'] as String;
      final prefix = _languagePrefixes[languageCode];
      if (prefix == null) {
        throw StateError(
          'No catalog ID prefix configured for language: $languageCode',
        );
      }

      final current = (row['catalog_id'] as String?)?.trim();
      if (current == null || current.isEmpty) continue;

      final pattern = RegExp('^${RegExp.escape(prefix)}(\\d{4})\$');
      final match = pattern.firstMatch(current);
      if (match == null) {
        throw StateError(
          'Invalid catalog ID "$current" for language $languageCode. '
          'Expected $prefix followed by four digits.',
        );
      }

      final number = int.parse(match.group(1)!);
      if (number > (nextNumbers[languageCode] ?? 0)) {
        nextNumbers[languageCode] = number;
      }
    }

    for (final row in rows) {
      final current = (row['catalog_id'] as String?)?.trim();
      if (current != null && current.isNotEmpty) continue;

      final internalId = row['id'] as String;
      final languageCode = row['language_code'] as String;
      final nextNumber = (nextNumbers[languageCode] ?? 0) + 1;
      final newId = _catalogId(languageCode, nextNumber);

      await txn.update(
        'editions',
        {'catalog_id': newId},
        where: 'id = ? AND (catalog_id IS NULL OR TRIM(catalog_id) = ?)',
        whereArgs: [internalId, ''],
      );
      nextNumbers[languageCode] = nextNumber;
    }
  }

  Future<void> _seedCatalog(Database db) async {
    final decoded = jsonDecode(
      await rootBundle.loadString('assets/data/catalog_seed.json'),
    ) as Map<String, dynamic>;
    final records = (decoded['records'] as List<dynamic>)
        .cast<Map<String, dynamic>>();

    // Load the supplementary bibliography records.
    final additionsDecoded = jsonDecode(
      await rootBundle.loadString('assets/data/catalog_additions.json'),
    ) as Map<String, dynamic>;
    final additions = (additionsDecoded['records'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    records.addAll(additions);

    // Identify every edition of the memoir from its Persian title.
    // This deliberately uses contains() so explanatory prefixes/suffixes
    // and multiple editions in the same language are included.
    final memoirEditionIds = <String, List<String>>{};
    for (final row in records) {
      final persianTitle = (row['persianTitle'] as String? ?? '').trim();
      if (!persianTitle.contains('خون دلی که لعل شد')) continue;

      final languageCode = row['languageCode'] as String;
      final editionId = row['id'] as String;
      (memoirEditionIds[languageCode] ??= <String>[]).add(editionId);
    }
    await db.transaction((txn) async {
      final languageNames = <String, String>{};
      final workTitles = <String, String?>{};

      for (final row in records) {
        final languageCode = row['languageCode'] as String;
        languageNames[languageCode] = row['languageName'] as String;

        final workId = row['workId'] as String;
        final persianTitle = row['persianTitle'] as String?;
        if (!workTitles.containsKey(workId) ||
            ((workTitles[workId] == null ||
                    workTitles[workId]!.trim().isEmpty) &&
                persianTitle != null &&
                persianTitle.trim().isNotEmpty)) {
          workTitles[workId] = persianTitle;
        }
      }

      for (final entry in languageNames.entries) {
        await txn.rawInsert(
          'INSERT INTO languages(code, name) VALUES(?, ?) '
          'ON CONFLICT(code) DO UPDATE SET name = excluded.name',
          [entry.key, entry.value],
        );
      }

      for (final entry in workTitles.entries) {
        await txn.rawInsert(
          'INSERT INTO works(id, persian_title) VALUES(?, ?) '
          'ON CONFLICT(id) DO UPDATE SET '
          'persian_title = COALESCE(excluded.persian_title, works.persian_title)',
          [entry.key, entry.value],
        );
      }

      for (final row in records) {
        await txn.rawInsert('''
          INSERT INTO editions(
            id, work_id, language_code, title, translator, author, editor,
            publisher, publication_place, publication_year, page_count,
            source_page, pdf_asset_path, pdf_remote_id, cover_image_path,
            summary_text, subjects, hashtags
          ) VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
          ON CONFLICT(id) DO UPDATE SET
            language_code = COALESCE(excluded.language_code, editions.language_code),
            title = COALESCE(excluded.title, editions.title),
            translator = COALESCE(excluded.translator, editions.translator),
            author = COALESCE(excluded.author, editions.author),
            editor = COALESCE(excluded.editor, editions.editor),
            publisher = COALESCE(excluded.publisher, editions.publisher),
            publication_place = COALESCE(excluded.publication_place, editions.publication_place),
            publication_year = COALESCE(excluded.publication_year, editions.publication_year),
            page_count = COALESCE(excluded.page_count, editions.page_count),
            source_page = COALESCE(excluded.source_page, editions.source_page),
            pdf_asset_path = COALESCE(excluded.pdf_asset_path, editions.pdf_asset_path),
            pdf_remote_id = COALESCE(excluded.pdf_remote_id, editions.pdf_remote_id),
            cover_image_path = COALESCE(excluded.cover_image_path, editions.cover_image_path),
            summary_text = COALESCE(excluded.summary_text, editions.summary_text),
            subjects = COALESCE(excluded.subjects, editions.subjects),
            hashtags = COALESCE(excluded.hashtags, editions.hashtags)
        ''', [
          row['id'],
          row['workId'],
          row['languageCode'],
          row['title'],
          row['translator'],
          row['author'],
          row['editor'],
          row['publisher'],
          row['publicationPlace'],
          row['publicationYear'],
          row['pageCount'],
          row['sourcePage'],
          row['pdfAssetPath'],
          row['pdfRemoteId'],
          row['coverImagePath'],
          row['summaryText'],
          row['subjects'],
          row['hashtags'],
        ]);
      }

      await _assignMissingCatalogIds(txn);

      final pdfAssetOverrides = <String, String>{
        'sw-edition-438823b46176': 'lib/pdf/منتخب خون دل سواحیلی.PDF',
        'ha-edition-46aa3f372ccf': 'lib/pdf/منتخب خون دل هوسا.PDF',
        'ps-edition-d06bc92ca25f': 'lib/pdf/منتخب خون دل پشتو.PDF',
        'ku-sor-edition-2df82ba222a8': 'lib/pdf/منتخب خون دل کوردی.PDF',
        'en-edition-2687e35a5d30': 'lib/pdf/منتخب سلول شماره ۱۴ .PDF',
      };

      for (final entry in pdfAssetOverrides.entries) {
        await txn.update(
          'editions',
          {'pdf_asset_path': entry.value},
          where: 'id = ? AND (pdf_asset_path IS NULL OR TRIM(pdf_asset_path) = ?)',
          whereArgs: [entry.key, ''],
        );
      }

      await txn.update(
        'editions',
        {'pdf_asset_path': null, 'pdf_remote_id': null},
        where: 'id = ?',
        whereArgs: ['kk-edition-0bd1e20551b9'],
      );

      // Attach reviewed memoir summaries to every matching edition.
      // Existing non-empty summaries are preserved. Matching editions are
      // discovered from the Persian title above, so all editions in a
      // language (including the five Azerbaijani and two Swahili editions)
      // are covered without hard-coding individual edition IDs.
      final memoirSummaries = <String, String>{
        'ar': arabicMemoirSummary,
        'az': azerbaijaniMemoirSummary,
        'bn': bengaliMemoirSummary,
        'bs': bosnianMemoirSummary,
        'de': germanMemoirSummary,
        'el': greekMemoirSummary,
        'en': _englishMemoirSummary,
        'es': spanishMemoirSummary,
        'fr': frenchMemoirSummary,
        'ha': hausaMemoirSummary,
        'it': italianMemoirSummary,
        'kk': kazakhMemoirSummary,
        'ku-sor': kurdishSoraniMemoirSummary,
        'ms': malayMemoirSummary,
        'ps': pashtoMemoirSummary,
        'ru': russianMemoirSummary,
        'sv': swedishMemoirSummary,
        'sw': swahiliMemoirSummary,
        'th': thaiMemoirSummary,
        'ur': urduMemoirSummary,
        'zh': chineseMemoirSummary,
      };

      for (final entry in memoirSummaries.entries) {
        final languageCode = entry.key;
        final summary = entry.value;
        for (final editionId
            in memoirEditionIds[languageCode] ?? const <String>[]) {
          await txn.update(
            'editions',
            {'summary_text': summary},
            where: '''
              id = ? AND language_code = ?
              AND (summary_text IS NULL OR TRIM(summary_text) = '')
            ''',
            whereArgs: [editionId, languageCode],
          );
        }
      }

      // Correct the Turkish edition metadata and attach its Turkish summary.
      // The publisher must remain FETA; it was merged into the Persian title
      // in the original seed data.
      await txn.update(
        'works',
        {'persian_title': 'خون دلی که لعل شد'},
        where: 'id = ?',
        whereArgs: ['work-893c3dffc990'],
      );

      await txn.update(
        'editions',
        {
          'publisher': 'FETA',
          'summary_text': _turkishMemoirSummary,
        },
        where: 'id = ? AND language_code = ?',
        whereArgs: ['tr-edition-9267c9e7500d', 'tr'],
      );

      await txn.update(
        'editions',
        {'audiobook_asset_path': _bengaliAudiobook},
        where: 'id = ? AND language_code = ?',
        whereArgs: [_bengaliEditionId, 'bn'],
      );
    });

    final seeded = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM editions'),
        ) ??
        0;
    if (seeded < records.length) {
      throw StateError(
        'Catalog seed incomplete: expected at least ${records.length}, loaded $seeded.',
      );
    }

    final missingIds = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM editions '
            'WHERE catalog_id IS NULL OR TRIM(catalog_id) = ?',[''],
          ),
        ) ??
        0;
    if (missingIds > 0) {
      throw StateError(
        'Catalog ID assignment incomplete: $missingIds editions have no catalog ID.',
      );
    }
  }

  Future<List<Book>> getBooks({
    String query = '',
    String? languageCode,
    String? publicationPlace,
  }) async {
    final db = await database;
    final conditions = <String>[];
    final args = <Object?>[];

    if (query.trim().isNotEmpty) {
      final pattern = '%${query.trim()}%';
      conditions.add('''
        (
          e.catalog_id LIKE ? OR e.title LIKE ? OR
          w.persian_title LIKE ? OR e.author LIKE ? OR e.translator LIKE ? OR
          e.editor LIKE ? OR e.publisher LIKE ? OR e.publication_place LIKE ? OR
          e.subjects LIKE ? OR e.hashtags LIKE ? OR l.name LIKE ? OR
          e.language_code LIKE ? OR
          CAST(e.publication_year AS TEXT) LIKE ?
        )
      ''');
      args.addAll(List<Object?>.filled(13, pattern));
    }

    if (languageCode != null && languageCode.isNotEmpty) {
      conditions.add('e.language_code = ?');
      args.add(languageCode);
    }
    if (publicationPlace != null && publicationPlace.isNotEmpty) {
      conditions.add('e.publication_place = ?');
      args.add(publicationPlace);
    }

    final where = conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';
    final rows = await db.rawQuery('''
      SELECT e.*, w.persian_title, l.name AS language_name
      FROM editions e
      JOIN works w ON w.id = e.work_id
      JOIN languages l ON l.code = e.language_code
      $where
      ORDER BY l.name COLLATE NOCASE, e.title COLLATE NOCASE, e.id
    ''', args);

    return rows.map(_mapBook).toList(growable: false);
  }
  Future<List<Book>> advancedSearch({
    String title = '',
    String authors = '',
    String publisher = '',
    String publicationPlace = '',
    String years = '',
    String keywords = '',
    String subjects = '',
    
  }) async {
    final db = await database;
    final conditions = <String>[];
    final args = <Object?>[];

    void addCondition(
      String column,
      String value, {
      String? alternateColumn,
    }) {
      final normalized = value.trim();
      if (normalized.isEmpty) return;
      if (alternateColumn == null) {
        conditions.add('$column LIKE ?');
        args.add('%$normalized%');
      } else {
        conditions.add('($column LIKE ? OR $alternateColumn LIKE ?)');
        args.addAll(['%$normalized%', '%$normalized%']);
      }
    }

    addCondition('e.title', title, alternateColumn: 'w.persian_title');

    final creator = authors.trim();
    if (creator.isNotEmpty) {
      conditions.add('(e.author LIKE ? OR e.translator LIKE ? OR e.editor LIKE ?)');
      final pattern = '%$creator%';
      args.addAll([pattern, pattern, pattern]);
    }

    addCondition('e.publisher', publisher);
    addCondition('e.publication_place', publicationPlace);
    addCondition('e.subjects', subjects); 
    addCondition('e.hashtags', keywords);

    final yearQuery = years.trim();
    if (yearQuery.isNotEmpty) {
      final range = RegExp(r'^(\d{1,4})\s*-\s*(\d{1,4})$').firstMatch(yearQuery);
      if (range != null) {
        final first = int.parse(range.group(1)!);
        final second = int.parse(range.group(2)!);
        conditions.add('e.publication_year BETWEEN ? AND ?');
        args.addAll([
          first < second ? first : second,
          first > second ? first : second,
        ]);
      } else {
        final year = int.tryParse(yearQuery);
        if (year != null) {
          conditions.add('e.publication_year = ?');
          args.add(year);
        } else {
          conditions.add('CAST(e.publication_year AS TEXT) LIKE ?');
          args.add('%$yearQuery%');
        }
      }
    }

    final where = conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';
    final rows = await db.rawQuery('''
      SELECT e.*, w.persian_title, l.name AS language_name
      FROM editions e
      JOIN works w ON w.id = e.work_id
      JOIN languages l ON l.code = e.language_code
      $where
      ORDER BY l.name COLLATE NOCASE, e.title COLLATE NOCASE, e.id
    ''', args);

    return rows.map(_mapBook).toList(growable: false);
  }

  Future<List<Map<String, Object?>>> getPublicationPlaces() async {
    final db = await database;
    return db.rawQuery('''
      SELECT e.publication_place AS place,
             COUNT(e.id) AS edition_count,
             COUNT(DISTINCT e.language_code) AS language_count
      FROM editions e
      WHERE e.publication_place IS NOT NULL
        AND TRIM(e.publication_place) <> ''
      GROUP BY e.publication_place
      ORDER BY e.publication_place COLLATE NOCASE
    ''');
  }

  Future<void> updateBookSummary(String bookId, String? summary) async {
    final db = await database;
    await db.update(
      'editions',
      {
        'summary_text':
            summary?.trim().isEmpty == true ? null : summary?.trim(),
      },
      where: 'catalog_id = ?',
      whereArgs: [bookId],
    );
  }

  Future<Book?> getBook(String bookId) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT e.*, w.persian_title, l.name AS language_name
      FROM editions e
      JOIN works w ON w.id = e.work_id
      JOIN languages l ON l.code = e.language_code
      WHERE e.catalog_id = ?
      LIMIT 1
    ''', [bookId]);

    return rows.isEmpty ? null : _mapBook(rows.first);
  }

  Future<List<Map<String, String>>> getLanguages() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT l.code, l.name, COUNT(e.id) AS edition_count
      FROM languages l
      LEFT JOIN editions e ON e.language_code = l.code
      GROUP BY l.code, l.name
      ORDER BY l.name COLLATE NOCASE
    ''');

    return rows
        .map((row) => {
              'code': row['code'] as String,
              'name': row['name'] as String,
              'count': '${row['edition_count']}',
            })
        .toList(growable: false);
  }

  Book _mapBook(Map<String, Object?> row) {
    final assetPath = row['pdf_asset_path'] as String?;
    final remoteId = row['pdf_remote_id'] as String?;
    final coverImagePath = row['cover_image_path'] as String?;

    return Book(
      id: row['id'] as String,
      catalogId: row['catalog_id'] as String?,
      title: row['title'] as String,
      originalTitle: row['persian_title'] as String?,
      persianTitle: row['persian_title'] as String?,
      language: row['language_name'] as String?,
      languageCode: row['language_code'] as String?,
      translator: row['translator'] as String?,
      author: row['author'] as String?,
      editor: row['editor'] as String?,
      publisher: row['publisher'] as String?,
      publicationPlace: row['publication_place'] as String?,
      publicationYear: row['publication_year'] as int?,
      pageCount: row['page_count'] as int?,
      sourcePage: row['source_page'] as int?,
      coverImagePath: coverImagePath,
      summaryText: row['summary_text'] as String?,
      subjects: row['subjects'] as String?,
      hashtags: row['hashtags'] as String?,
      audiobookAssetPath: row['audiobook_asset_path'] as String?,
      pdfSource: assetPath != null
          ? AssetPdfSource(assetPath)
          : remoteId != null
              ? RemotePdfSource(remoteId)
              : null,
    );
  }
}
