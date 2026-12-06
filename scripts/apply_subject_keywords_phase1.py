#!/usr/bin/env python3
"""Safe, assertion-based Phase 1 patch for Aminbookhouse.

Run from the root of EACH Flutter repository:
    python scripts/apply_subject_keywords_phase1.py

Only these two files are changed:
  lib/data/catalog_database.dart
  lib/screens/advanced_search_screen.dart

The script aborts before writing if the expected source does not match.
It does not change branding, icons, release workflows, covers, PDFs, IDs,
seed files, database versions, or existing bibliographic fields.
"""
from pathlib import Path
import sys

ROOT = Path.cwd()

def replace_once(text: str, old: str, new: str, label: str) -> str:
    count = text.count(old)
    if count != 1:
        raise RuntimeError(f"{label}: expected 1 match, found {count}")
    return text.replace(old, new, 1)

def replace_n(text: str, old: str, new: str, expected: int, label: str) -> str:
    count = text.count(old)
    if count != expected:
        raise RuntimeError(f"{label}: expected {expected} matches, found {count}")
    return text.replace(old, new)

def patch_database(text: str, android: bool) -> str:
    if android:
        text = replace_once(
            text,
            "e.subjects LIKE ? OR l.name LIKE ? OR e.language_code LIKE ? OR\n"
            "          CAST(e.publication_year AS TEXT) LIKE ?",
            "e.subjects LIKE ? OR e.hashtags LIKE ? OR l.name LIKE ? OR e.language_code LIKE ? OR\n"
            "          CAST(e.publication_year AS TEXT) LIKE ?",
            "Android simple search must include Keywords",
        )
        text = replace_once(
            text,
            "args.addAll(List<Object?>.filled(12, pattern));",
            "args.addAll(List<Object?>.filled(13, pattern));",
            "Android simple search placeholder count",
        )
        text = replace_once(
            text,
            "    String years = '',\n    String subjects = '',\n  }) async {",
            "    String years = '',\n    String subjects = '',\n    String keywords = '',\n  }) async {",
            "Android advancedSearch signature",
        )
        subject_block = """    if (subjectTerms.isNotEmpty) {
      final subjectConditions = <String>[];
      for (final term in subjectTerms) {
        subjectConditions.add(
          "instr(lower(coalesce(e.subjects, '')), lower(?)) > 0",
        );
        args.add(term);
      }
      conditions.add('(' + subjectConditions.join(' OR ') + ')');
    }
"""
        keyword_block = subject_block + """
    final keywordTerms = keywords
        .split(RegExp(r'[,;|\\n]+'))
        .map((term) => term.trim())
        .where((term) => term.isNotEmpty)
        .toList(growable: false);

    if (keywordTerms.isNotEmpty) {
      final keywordConditions = <String>[];
      for (final term in keywordTerms) {
        keywordConditions.add(
          "instr(lower(coalesce(e.hashtags, '')), lower(?)) > 0",
        );
        args.add(term);
      }
      conditions.add('(' + keywordConditions.join(' OR ') + ')');
    }
"""
        text = replace_once(
            text, subject_block, keyword_block,
            "Android independent Keywords SQL filter",
        )
        text = replace_once(
            text,
            "      subjects: row['subjects'] as String?,\n"
            "      audiobookAssetPath:",
            "      subjects: row['subjects'] as String?,\n"
            "      hashtags: row['hashtags'] as String?,\n"
            "      audiobookAssetPath:",
            "Android Book mapping must preserve Keywords",
        )
    else:
        text = replace_once(
            text,
            "    String years = '',\n    String subjects = '',\n  }) async {",
            "    String years = '',\n    String subjects = '',\n    String keywords = '',\n  }) async {",
            "Windows advancedSearch signature",
        )
        text = replace_once(
            text,
            "    addCondition('e.subjects', subjects, alternateColumn: 'e.hashtags');",
            "    addCondition('e.subjects', subjects);\n"
            "    addCondition('e.hashtags', keywords);",
            "Windows independent Subjects and Keywords filters",
        )
    return text

def patch_screen(text: str) -> str:
    text = replace_once(
        text,
        "  final _subjects = TextEditingController();\n",
        "  final _subjects = TextEditingController();\n"
        "  final _keywords = TextEditingController();\n",
        "Advanced Search Keywords controller",
    )
    text = replace_once(
        text,
        "publicationPlace: _place.text, years: _years.text, subjects: _subjects.text));",
        "publicationPlace: _place.text, years: _years.text, subjects: _subjects.text,\n"
        "    keywords: _keywords.text));",
        "Advanced Search Keywords argument",
    )
    old_list = "[_title, _authors, _publisher, _place, _years, _subjects]"
    new_list = "[_title, _authors, _publisher, _place, _years, _subjects, _keywords]"
    text = replace_n(
        text, old_list, new_list, 2,
        "Advanced Search clear and dispose controller lists",
    )
    text = replace_once(
        text,
        "_field('Years', _years, hint: 'e.g. 2015 or 2010-2020'), _field('Subjects', _subjects),",
        "_field('Years', _years, hint: 'e.g. 2015 or 2010-2020'),\n"
        "        _field('Subjects', _subjects), _field('Keywords', _keywords),",
        "Advanced Search Keywords input",
    )
    return text

def main() -> int:
    if not (ROOT / "pubspec.yaml").is_file():
        print("Run from the Flutter repository root: pubspec.yaml not found.", file=sys.stderr)
        return 2

    db_path = "lib/data/catalog_database.dart"
    screen_path = "lib/screens/advanced_search_screen.dart"
    db_file = ROOT / db_path
    screen_file = ROOT / screen_path
    if not db_file.is_file() or not screen_file.is_file():
        print("Required source files are missing. No changes made.", file=sys.stderr)
        return 2

    db_original = db_file.read_text(encoding="utf-8")
    screen_original = screen_file.read_text(encoding="utf-8")

    # The Android simple-search SQL has 12 placeholders and does not include
    # e.hashtags. The Windows version already includes it.
    android = "e.subjects LIKE ? OR l.name LIKE ?" in db_original

    try:
        db_updated = patch_database(db_original, android)
        screen_updated = patch_screen(screen_original)
    except Exception as exc:
        print(f"PATCH ABORTED — no files written: {exc}", file=sys.stderr)
        return 1

    # Both files are written only after every assertion has passed.
    db_file.write_text(db_updated, encoding="utf-8", newline="\n")
    screen_file.write_text(screen_updated, encoding="utf-8", newline="\n")

    print("PATCH APPLIED:")
    print(f"  {db_path}")
    print(f"  {screen_path}")
    print("Run: dart format lib/data/catalog_database.dart lib/screens/advanced_search_screen.dart")
    print("Then run: flutter analyze && flutter test")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
