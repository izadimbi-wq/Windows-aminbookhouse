# Aminbookhouse

Multilingual digital bibliography of translated works.

## Current release baseline

- Current application version: `0.1.33+34`
- Last application update: `2026-12-18`
- Existing catalog records, cover assets, read-only PDF behavior, search, summaries, appearance preferences and report exports must be preserved.

## Agreed next-release work

- Replace the Countries entry point with **Subjects & Hashtags**.
- Replace the unused Articles entry point with the same subject index; do not fabricate article records.
- Connect each subject and hashtag to matching catalog books.
- Add a three-line navigation drawer containing reports, appearance settings, version information and last-update information.
- Preserve report exports (PDF, XLSX and print) and existing catalog/search behavior.
- Improve Urdu and other RTL text rendering using the bundled Arabic-script font and explicit text direction.
- Keep the official brand logo, existing covers and splash screen unchanged.

## Subject-index data quality

The current catalog seed contains bibliographic titles but does not contain a verified subject/tag field. The proposed subject index therefore uses a controlled set of subject labels and matches only words found in each record's title or Persian title. These matches are title-derived suggestions, not manually verified subject metadata. Before describing the taxonomy as authoritative, editorial review is required.

## Build and verification

Run `flutter pub get`, `flutter analyze`, `flutter test`, and `flutter build apk --release`. Verify the subject-to-book links, drawer navigation, Urdu shaping/RTL, report exports and preservation of the installed catalog before publishing.
