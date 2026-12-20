
import 'package:flutter/widgets.dart';

const _labels = <String, Map<String, String>>{
  'ar': {'title':'العنوان','persianTitle':'العنوان الفارسي','language':'اللغة','translator':'المترجم','publisher':'الناشر','place':'مكان النشر','year':'سنة النشر','pages':'عدد الصفحات','sourcePage':'صفحة المصدر','summary':'ملخص الكتاب'},
  'ur': {'title':'عنوان','persianTitle':'فارسی عنوان','language':'زبان','translator':'مترجم','publisher':'ناشر','place':'مقامِ اشاعت','year':'سنِ اشاعت','pages':'صفحات','sourcePage':'ماخذ کا صفحہ','summary':'کتاب کا خلاصہ'},
  'fa': {'title':'عنوان','persianTitle':'عنوان فارسی','language':'زبان','translator':'مترجم','publisher':'ناشر','place':'محل نشر','year':'سال انتشار','pages':'تعداد صفحات','sourcePage':'صفحه منبع','summary':'خلاصه کتاب','edition':'ویرایش','printingNumber':'نوبت چاپ','series':'فروست','volumeNumber':'شماره جلد'},
  'en': {'title':'Title','persianTitle':'Persian title','language':'Language','translator':'Translator','publisher':'Publisher','place':'Publication place','year':'Publication year','pages':'Pages','sourcePage':'Source page','summary':'Book summary','edition':'Edition','printingNumber':'Printing number','series':'Series','volumeNumber':'Volume number'},
  'tr': {'title':'Başlık','persianTitle':'Farsça başlık','language':'Dil','translator':'Çevirmen','publisher':'Yayınevi','place':'Yayın yeri','year':'Yayın yılı','pages':'Sayfa sayısı','sourcePage':'Kaynak sayfa','summary':'Kitap özeti'},
  'az': {'title':'Başlıq','persianTitle':'Farsca başlıq','language':'Dil','translator':'Tərcüməçi','publisher':'Nəşriyyat','place':'Nəşr yeri','year':'Nəşr ili','pages':'Səhifələr','sourcePage':'Mənbə səhifəsi','summary':'Kitabın xülasəsi'},
  'fr': {'title':'Titre','persianTitle':'Titre persan','language':'Langue','translator':'Traducteur','publisher':'Éditeur','place':'Lieu de publication','year':'Année de publication','pages':'Pages','sourcePage':'Page source','summary':'Résumé du livre'},
  'es': {'title':'Título','persianTitle':'Título persa','language':'Idioma','translator':'Traductor','publisher':'Editorial','place':'Lugar de publicación','year':'Año de publicación','pages':'Páginas','sourcePage':'Página de origen','summary':'Resumen del libro'},
  'de': {'title':'Titel','persianTitle':'Persischer Titel','language':'Sprache','translator':'Übersetzer','publisher':'Verlag','place':'Erscheinungsort','year':'Erscheinungsjahr','pages':'Seiten','sourcePage':'Quellseite','summary':'Buchzusammenfassung'},
  'ms': {'title':'Tajuk','persianTitle':'Tajuk Parsi','language':'Bahasa','translator':'Penterjemah','publisher':'Penerbit','place':'Tempat terbit','year':'Tahun terbit','pages':'Halaman','sourcePage':'Halaman sumber','summary':'Ringkasan buku'},
  'sq': {'title':'Titulli','persianTitle':'Titulli persian','language':'Gjuha','translator':'Përkthyesi','publisher':'Botuesi','place':'Vendi i botimit','year':'Viti i botimit','pages':'Faqet','sourcePage':'Faqja e burimit','summary':'Përmbledhje e librit'},
  'sw': {'title':'Kichwa','persianTitle':'Kichwa cha Kiajemi','language':'Lugha','translator':'Mfasiri','publisher':'Mchapishaji','place':'Mahali pa uchapishaji','year':'Mwaka wa uchapishaji','pages':'Kurasa','sourcePage':'Ukurasa wa chanzo','summary':'Muhtasari wa kitabu'},
  'bn': {'title':'শিরোনাম','persianTitle':'ফারসি শিরোনাম','language':'ভাষা','translator':'অনুবাদক','publisher':'প্রকাশক','place':'প্রকাশনার স্থান','year':'প্রকাশের বছর','pages':'পৃষ্ঠা','sourcePage':'উৎস পৃষ্ঠা','summary':'বইয়ের সারাংশ'},
  'ru': {'title':'Название','persianTitle':'Персидское название','language':'Язык','translator':'Переводчик','publisher':'Издательство','place':'Место издания','year':'Год издания','pages':'Страницы','sourcePage':'Страница источника','summary':'Краткое содержание'},
  'hi': {'title':'शीर्षक','persianTitle':'फ़ारसी शीर्षक','language':'भाषा','translator':'अनुवादक','publisher':'प्रकाशक','place':'प्रकाशन स्थान','year':'प्रकाशन वर्ष','pages':'पृष्ठ','sourcePage':'स्रोत पृष्ठ','summary':'पुस्तक सारांश'},
  'bs': {'title':'Naslov','persianTitle':'Perzijski naslov','language':'Jezik','translator':'Prevodilac','publisher':'Izdavač','place':'Mjesto izdanja','year':'Godina izdanja','pages':'Stranice','sourcePage':'Izvorna stranica','summary':'Sažetak knjige'},
  'ha': {'title':'Take','persianTitle':'Taken Farisanci','language':'Harshe','translator':'Mai fassara','publisher':'Mawallafi','place':'Wurin bugawa','year':'Shekarar bugawa','pages':'Shafuka','sourcePage':'Shafin tushe','summary':'Takaitaccen bayani'},
  'ps': {'title':'سرلیک','persianTitle':'فارسي سرلیک','language':'ژبه','translator':'ژباړن','publisher':'خپرندوی','place':'د خپرېدو ځای','year':'د خپرېدو کال','pages':'پاڼې','sourcePage':'د سرچینې پاڼه','summary':'د کتاب لنډیز'},
  'it': {'title':'Titolo','persianTitle':'Titolo persiano','language':'Lingua','translator':'Traduttore','publisher':'Editore','place':'Luogo di pubblicazione','year':'Anno di pubblicazione','pages':'Pagine','sourcePage':'Pagina fonte','summary':'Riassunto del libro'},
  'sv': {'title':'Titel','persianTitle':'Persisk titel','language':'Språk','translator':'Översättare','publisher':'Förlag','place':'Utgivningsort','year':'Utgivningsår','pages':'Sidor','sourcePage':'Källsida','summary':'Boksammanfattning'},
  'kk': {'title':'Тақырып','persianTitle':'Парсыша атауы','language':'Тіл','translator':'Аудармашы','publisher':'Баспагер','place':'Басылған жері','year':'Басылған жылы','pages':'Беттер','sourcePage':'Дереккөз беті','summary':'Кітаптың қысқаша мазмұны'},
  'ku': {'title':'Sernav','persianTitle':'Sernavê farisî','language':'Ziman','translator':'Werger','publisher':'Weşanger','place':'Cihê weşanê','year':'Sala weşanê','pages':'Rûpel','sourcePage':'Rûpela çavkaniyê','summary':'Kurteya pirtûkê'},
  'ku-sor': {'title':'ناونیشان','persianTitle':'ناونیشانی فارسی','language':'زمان','translator':'وەرگێڕ','publisher':'بڵاوکەرەوە','place':'شوێنی بڵاوکردنەوە','year':'ساڵی بڵاوکردنەوە','pages':'لاپەڕەکان','sourcePage':'لاپەڕەی سەرچاوە','summary':'پوختەی کتێب'},
  'th': {'title':'ชื่อเรื่อง','persianTitle':'ชื่อภาษาเปอร์เซีย','language':'ภาษา','translator':'ผู้แปล','publisher':'สำนักพิมพ์','place':'สถานที่พิมพ์','year':'ปีที่พิมพ์','pages':'จำนวนหน้า','sourcePage':'หน้าแหล่งข้อมูล','summary':'เรื่องย่อหนังสือ'},
  'zh': {'title':'书名','persianTitle':'波斯语书名','language':'语言','translator':'译者','publisher':'出版社','place':'出版地','year':'出版年份','pages':'页数','sourcePage':'来源页码','summary':'图书简介'},
  'el': {'title':'Τίτλος','persianTitle':'Περσικός τίτλος','language':'Γλώσσα','translator':'Μεταφραστής','publisher':'Εκδότης','place':'Τόπος έκδοσης','year':'Έτος έκδοσης','pages':'Σελίδες','sourcePage':'Σελίδα πηγής','summary':'Περίληψη βιβλίου'},
};

String bibliographicLabel(String key, String? languageCode) =>
    _labels[languageCode]?[key] ?? _labels['en']![key] ?? key;

const _rtlLanguageCodes = <String>{
  'ar', 'ur', 'fa', 'ps', 'ku', 'ku-sor', 'ckb', 'kmr',
};

TextDirection bookTextDirection(String? languageCode) =>
    _rtlLanguageCodes.contains(languageCode?.toLowerCase())
        ? TextDirection.rtl
        : TextDirection.ltr;

/// انتخاب خودکار فونت متناسب با زبان کتاب
String? bookFontFamily(String? languageCode) {
  switch (languageCode?.toLowerCase()) {
    case 'fa':
      return 'BLotus';

    case 'ur':
      return 'NotoNastaliqUrdu';

    case 'ps':
      return 'NotoNaskhArabic';

    case 'ar':
    case 'ku':
    case 'ku-sor':
    case 'ckb':
    case 'kmr':
      return 'NotoSansArabic';

    // East Asian and South Asian font support is deferred.
    case 'hi':
    case 'bn':
    case 'zh':
    case 'th':
      return null;

    default:
      return 'NotoSans';
  }
}

/// Persian fields always use B Lotus.
String persianFieldFontFamily() => 'BLotus';
