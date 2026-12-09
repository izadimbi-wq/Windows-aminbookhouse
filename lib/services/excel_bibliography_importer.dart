
  String _resolveLanguageCode(
    Map<String, String> record,
    String bookId,
  ) {
    final normalizedId = bookId.trim().toUpperCase();
    final match = RegExp(
      r'^([A-Z]{2,8})(\d{4})$',
    ).firstMatch(normalizedId);

    if (match == null) {
      throw FormatException(
        'Invalid Book ID "$bookId". '
        'Expected language prefix followed by four digits, '
        'for example UR0001 or ARM0001.',
      );
    }

    final prefix = match.group(1)!;
    final suppliedCode = _value(record, 'languageCode')
        .trim()
        .toLowerCase();
    final legacyCode = _prefixToLanguage[prefix];

    if (legacyCode != null) {
      if (suppliedCode.isNotEmpty && suppliedCode != legacyCode) {
        throw FormatException(
          'Book ID $normalizedId does not match languageCode '
          '$suppliedCode. Expected $legacyCode.',
        );
      }
      return legacyCode;
    }

    if (suppliedCode.isEmpty) {
      throw FormatException(
        'New language prefix "$prefix" requires a Language Code. '
        'For example, ARM0001 must provide languageCode "hy".',
      );
    }

    return suppliedCode;
  }
    final prefix = match.group(1)!;
    final suppliedCode = _value(record, 'languageCode')
        .trim()
        .toLowerCase();

    const legacyPrefixToLanguage = <String, String>{
      'AR': 'ar',
      'EN': 'en',
      'FA': 'fa',
      'UR': 'ur',
      'TR': 'tr',
      'KK': 'kk',
      'HA': 'ha',
      'SW': 'sw',
      'PS': 'ps',
      'KU': 'ku',
      'KS': 'ku-sor',
      'SQ': 'sq',
      'DE': 'de',
      'ES': 'es',
      'IT': 'it',
      'SV': 'sv',
      'MS': 'ms',
      'BN': 'bn',
      'BS': 'bs',
      'AZ': 'az',
      'TH': 'th',
      'ZH': 'zh',
      'RU': 'ru',
      'FR': 'fr',
      'HI': 'hi',
      'PT': 'pt',
      'EL': 'el',
    };

    final expectedCode =
        legacyPrefixToLanguage[prefix] ?? prefix.toLowerCase();

    if (suppliedCode.isNotEmpty &&
        suppliedCode != expectedCode) {
      throw FormatException(
        'Book ID $normalizedId does not match languageCode '
        '$suppliedCode. Expected $expectedCode.',
      );
    }

    return expectedCode;
  }
