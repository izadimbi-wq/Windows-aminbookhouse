
class BookIdValidator {
  BookIdValidator._();

  // These are the two-letter prefixes used by
  // ExcelBibliographyImporter, including KS -> ku-sor.
  static const Set<String> supportedPrefixes = {
    'AR', 'EN', 'FA', 'UR', 'TR', 'KK', 'HA', 'SW', 'PS',
    'KU', 'KS', 'SQ', 'DE', 'ES', 'IT', 'SV', 'MS', 'BN',
    'BS', 'AZ', 'TH', 'ZH', 'RU', 'FR', 'HI', 'PT', 'EL',
  };

  static final RegExp _pattern = RegExp(r'^([A-Z]{2})([0-9]{4})$');

  static bool isValid(String? value) {
    if (value == null) return false;

    final match = _pattern.firstMatch(value.trim().toUpperCase());

    return match != null &&
        supportedPrefixes.contains(match.group(1));
  }

  static String? normalize(String? value) {
    if (value == null) return null;

    final normalized = value.trim().toUpperCase();

    return isValid(normalized) ? normalized : null;
  }

  static String? extractPrefix(String? value) {
    if (value == null) return null;

    final match = _pattern.firstMatch(value.trim().toUpperCase());

    if (match == null ||
        !supportedPrefixes.contains(match.group(1))) {
      return null;
    }

    return match.group(1);
  }

  static int? extractNumber(String? value) {
    if (value == null) return null;

    final match = _pattern.firstMatch(value.trim().toUpperCase());

    if (match == null ||
        !supportedPrefixes.contains(match.group(1))) {
      return null;
    }

    return int.tryParse(match.group(2)!);
  }

  static String? nextBookId(String prefix, int lastNumber) {
    final normalizedPrefix = prefix.trim().toUpperCase();

    if (!supportedPrefixes.contains(normalizedPrefix)) {
      return null;
    }

    if (lastNumber < 0 || lastNumber >= 9999) {
      return null;
    }

    return '$normalizedPrefix'
        '${(lastNumber + 1).toString().padLeft(4, '0')}';
  }
}
