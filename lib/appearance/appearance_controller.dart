import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ReadingPalette {
  const ReadingPalette(this.id, this.name, this.lightBackground, this.lightText, this.darkBackground, this.darkText, this.seed);
  final String id;
  final String name;
  final Color lightBackground;
  final Color lightText;
  final Color darkBackground;
  final Color darkText;
  final Color seed;
}

class AppearanceController extends ChangeNotifier {
  AppearanceController() { _load(); }

  static const palettes = <ReadingPalette>[
    ReadingPalette('classic', 'Classic White', Color(0xFFFFFFFF), Color(0xFF202124), Color(0xFF202124), Color(0xFFF1F1F1), Color(0xFF1B7890)),
    ReadingPalette('paper', 'Warm Paper', Color(0xFFF5EBD7), Color(0xFF463A2C), Color(0xFF29251F), Color(0xFFF1E7D5), Color(0xFF9A7444)),
    ReadingPalette('green', 'Soft Green', Color(0xFFE8F0E5), Color(0xFF294333), Color(0xFF202A24), Color(0xFFE1EDE4), Color(0xFF477B59)),
    ReadingPalette('blue', 'Cool Blue', Color(0xFFE7EDF5), Color(0xFF30435A), Color(0xFF202832), Color(0xFFE3EBF6), Color(0xFF547CA8)),
    ReadingPalette('lavender', 'Lavender', Color(0xFFE9E4F1), Color(0xFF493B5B), Color(0xFF2B2633), Color(0xFFECE5F5), Color(0xFF79639A)),
    ReadingPalette('slate', 'Dark Slate', Color(0xFFE7E9EC), Color(0xFF30343B), Color(0xFF30343B), Color(0xFFF5F5F5), Color(0xFF596579)),
  ];

  bool isNight = false;
  String paletteId = 'paper';
  bool _ready = false;

  ReadingPalette get palette => palettes.firstWhere((p) => p.id == paletteId, orElse: () => palettes[1]);
  bool get ready => _ready;

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      isNight = prefs.getBool('appearance_night') ?? false;
      paletteId = prefs.getString('appearance_palette') ?? 'paper';
    } catch (_) {
      // Keep safe defaults in widget tests or if platform storage is unavailable.
    }
    _ready = true;
    notifyListeners();
  }

  Future<void> toggleMode() async {
    isNight = !isNight;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('appearance_night', isNight);
    } catch (_) { /* Appearance still changes for the current session. */ }
  }

  Future<void> setPalette(String id) async {
    if (!palettes.any((p) => p.id == id)) return;
    paletteId = id;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('appearance_palette', id);
    } catch (_) { /* Appearance still changes for the current session. */ }
  }

  ThemeData get theme {
    final brightness = isNight ? Brightness.dark : Brightness.light;
    final background = isNight ? palette.darkBackground : palette.lightBackground;
    final foreground = isNight ? palette.darkText : palette.lightText;
    final scheme = ColorScheme.fromSeed(seedColor: palette.seed, brightness: brightness, surface: background);
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      cardColor: isNight ? const Color(0xFF353A42) : Colors.white,
      appBarTheme: AppBarTheme(
        backgroundColor: isNight ? const Color(0xFF202832) : const Color(0xFF172B43),
        foregroundColor: Colors.white,
      ),
      textTheme: ThemeData(brightness: brightness).textTheme.apply(bodyColor: foreground, displayColor: foreground),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isNight ? const Color(0xFF3A4049) : Colors.white,
      ),
    );
  }
}

/// Shared app-wide appearance preferences.
final appAppearance = AppearanceController();
