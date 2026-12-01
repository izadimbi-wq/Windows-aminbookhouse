Aminbookhouse – remaining fixes (source patch)

Files in this package are replacements for the same paths in the repository.

Changes:
1. Hashtag chips now filter the books by hashtag-specific title keywords.
2. Search within a selected subject/hashtag filters the actual catalog records.
3. Book titles in the subject index use RTL/LTR direction based on the book language.
4. The old Articles route now opens the real subject index; no fictional articles are added.
5. The old Countries route is redirected to the agreed subject index for backward compatibility.
6. The Home drawer's Reports entry already opens CatalogScreen, where the existing PDF, Excel and Print actions are available. No extra report implementation is needed.

Important:
- Subject and hashtag matching is title-keyword based, not manually verified editorial metadata.
- Only books whose recorded titles match the keywords are shown.
- This package does not alter the database, book records, PDF files, covers, app logo, or splash screen.
- After replacing these files, run: flutter pub get, flutter analyze, flutter test, flutter build apk --release.
