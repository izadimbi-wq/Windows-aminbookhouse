
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdminAuthService {
  static const String _saltKey = 'aminbookhouse_admin_salt';
  static const String _hashKey = 'aminbookhouse_admin_hash';

  static const int _iterations = 120000;
  static const int _keyLength = 32;

  static Future<bool> isConfigured() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.containsKey(_saltKey) &&
        prefs.containsKey(_hashKey);
  }

  static Future<void> createPassword(String password) async {
    if (password.length < 10) {
      throw ArgumentError(
        'Password must contain at least 10 characters.',
      );
    }

    final random = Random.secure();

    final salt = List<int>.generate(
      16,
      (_) => random.nextInt(256),
    );

    final hash = _derive(password, salt);

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _saltKey,
      base64Encode(salt),
    );

    await prefs.setString(
      _hashKey,
      base64Encode(hash),
    );
  }

  static Future<bool> verifyPassword(String password) async {
    final prefs = await SharedPreferences.getInstance();

    final saltText = prefs.getString(_saltKey);
    final hashText = prefs.getString(_hashKey);

    if (saltText == null || hashText == null) {
      return false;
    }

    final expected = base64Decode(hashText);
    final actual = _derive(
      password,
      base64Decode(saltText),
    );

    if (expected.length != actual.length) {
      return false;
    }

    var difference = 0;

    for (var i = 0; i < expected.length; i++) {
      difference |= expected[i] ^ actual[i];
    }

    return difference == 0;
  }

  static Future<void> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    final valid = await verifyPassword(currentPassword);

    if (!valid) {
      throw StateError(
        'The current password is incorrect.',
      );
    }

    await createPassword(newPassword);
  }

  static List<int> _derive(
    String password,
    List<int> salt,
  ) {
    final hmac = Hmac(
      sha256,
      utf8.encode(password),
    );

    final output = <int>[];

    for (var block = 1; output.length < _keyLength; block++) {
      final input = [
        ...salt,
        (block >> 24) & 255,
        (block >> 16) & 255,
        (block >> 8) & 255,
        block & 255,
      ];

      var u = hmac.convert(input).bytes;
      final accumulator = List<int>.from(u);

      for (var round = 1; round < _iterations; round++) {
        u = hmac.convert(u).bytes;

        for (var i = 0; i < accumulator.length; i++) {
          accumulator[i] ^= u[i];
        }
      }

      output.addAll(accumulator);
    }

    return output.sublist(0, _keyLength);
  }
}

