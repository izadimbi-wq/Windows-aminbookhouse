Aminbookhouse — official logo launcher icon correction

Replace these two files in the repository:
- pubspec.yaml
- .github/workflows/main.yml

The launcher icon source is intentionally the existing official artwork:
assets/brand/amin_publication_logo.png

No replacement logo artwork is included or generated. The adaptive Android
icon uses the same official logo on the approved navy background (#0F1B29).
The CI workflow runs `dart run flutter_launcher_icons` after `flutter pub get`
and before analysis/tests/build, so generated mipmaps are included in the APK.

Version: 0.1.23+24

Important: ensure `assets/brand/amin_publication_logo.png` remains present in
the repository and is not overwritten by an older ZIP. Then push the two
replacement files and download the APK from the newly triggered Actions run.
