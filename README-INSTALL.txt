Aminbookhouse — Navigation and RTL patch
=========================================

Files included
--------------
- lib/screens/home_screen.dart
  Explicit hamburger button, guaranteed drawer opening, real catalog export
  route for Reports, synchronized displayed version, and Persian menu labels.
- lib/l10n/bibliographic_labels.dart
  Shared language direction and font-family helpers.
- PATCHES-RTL.txt
  Exact, small changes for catalog, subjects, book details, advanced search,
  and stale test expectations.

Apply
-----
1. Replace the two included Dart files at the same paths in the repository.
2. Apply the small changes listed in PATCHES-RTL.txt.
3. Do not change the official logo, database, catalog seed, cover files,
   PDF assets, package ID, or signing configuration.
4. Run:
     flutter pub get
     dart format lib
     flutter analyze
     flutter test
     flutter build apk --release

Important verification note
---------------------------
The GitHub source was inspected, but this patch has not been compiled in a
Flutter SDK environment in this session. Do not publish the APK until the
commands above pass and the drawer, RTL book titles, Urdu glyphs, PDF/XLSX
exports and print flow are checked on an Android device.

Version note
------------
The repository pubspec.yaml currently declares 0.1.23+24. The included
home_screen.dart uses that exact value. Keep them synchronized when the
release version is changed.
