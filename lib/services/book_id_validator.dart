
class BookIdValidator {
  BookIdValidator._();

  // Book ID = language prefix + exactly four digits.
  // Examples: UR0001, AR0001, ARM0001.
  static final RegExp _pattern =
      RegExp(r'^([A-Z]{2,8})([0-9]{4})$');

  static bool isValid(String? value) {
    if (value == null) return false;
    return _pattern.hasMatch(value.trim().toUpperCase());
  }

  static String? normalize(String? value) {
    if (value == null) return null;
    final normalized = value.trim().toUpperCase();
    return isValid(normalized) ? normalized : null;
  }

  static String? extractPrefix(String? value) {
    if (value == null) return null;
    final match = _pattern.firstMatch(value.trim().toUpperCase());
    return match?.group(1);
  }

  static int? extractNumber(String? value) {
    if (value == null) return null;
    final match = _pattern.firstMatch(value.trim().toUpperCase());
    if (match == null) return null;
    return int.tryParse(match.group(2)!);
  }

  static String? nextBookId(String prefix, int lastNumber) {
    final normalizedPrefix = prefix.trim().toUpperCase();

    if (!RegExp(r'^[A-Z]{2,8}$').hasMatch(normalizedPrefix)) {
      return null;
    }

    if (lastNumber < 0 || lastNumber >= 9999) {
      return null;
    }

    return '$normalizedPrefix'
        '${(lastNumber + 1).toString().padLeft(4, '0')}';
  }
}
