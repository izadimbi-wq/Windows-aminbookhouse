
#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
Aminbookhouse - Keep PNG covers only.

Default: DRY RUN
Apply: python scripts/keep_png_covers.py --apply

Safety:
- Keeps all PNG files.
- Deletes JPG/JPEG only when a PNG with the same filename stem exists.
- Refuses deletion if a JPG filename is referenced in text files.
- Never changes catalog, database, PDF, audio or sync files.
"""

import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BOOKS = ROOT / "assets" / "books"

TEXT_EXTENSIONS = {
    ".json", ".dart", ".yaml", ".yml",
    ".md", ".txt", ".csv", ".xml", ".py"
}

IMAGE_EXTENSIONS = {".jpg", ".jpeg"}


def find_references(filename):
    refs = []

    for path in ROOT.rglob("*"):
        if not path.is_file():
            continue

        if any(x in path.parts for x in (
            ".git", "build", ".dart_tool",
            ".gradle", "node_modules"
        )):
            continue

        if path.suffix.lower() not in TEXT_EXTENSIONS:
            continue

        try:
            content = path.read_text(
                encoding="utf-8", errors="ignore"
            )
            if filename.lower() in content.lower():
                refs.append(path.relative_to(ROOT))
        except OSError:
            pass

    return refs


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Delete verified JPG files"
    )
    args = parser.parse_args()

    if not BOOKS.is_dir():
        print(f"ERROR: Missing folder: {BOOKS}")
        sys.exit(1)

    png_files = {
        p.stem.lower(): p
        for p in BOOKS.iterdir()
        if p.is_file() and p.suffix.lower() == ".png"
    }

    jpg_files = sorted(
        p for p in BOOKS.iterdir()
        if p.is_file() and p.suffix.lower() in IMAGE_EXTENSIONS
    )

    candidates = []
    preserved = []

    print("=" * 60)
    print("AMINBOOKHOUSE - KEEP PNG COVERS")
    print(f"PNG files: {len(png_files)}")
    print(f"JPG/JPEG files: {len(jpg_files)}")
    print(f"Mode: {'APPLY' if args.apply else 'DRY RUN'}")
    print("=" * 60)

    for jpg in jpg_files:
        png = png_files.get(jpg.stem.lower())

        if png is None:
            print(f"PRESERVE - matching PNG missing: {jpg.name}")
            preserved.append(jpg)
            continue

        refs = find_references(jpg.name)

        if refs:
            print(f"PRESERVE - JPG still referenced: {jpg.name}")
            for ref in refs:
                print(f"  Reference: {ref}")
            preserved.append(jpg)
            continue

        candidates.append(jpg)
        print(f"VERIFIED: {jpg.name} -> KEEP {png.name}")

    print("-" * 60)
    print(f"Verified JPG deletion candidates: {len(candidates)}")
    print(f"Preserved JPG files: {len(preserved)}")

    if not args.apply:
        print("DRY RUN ONLY. No files deleted.")
        print("Review results, then run with --apply.")
        return

    deleted = 0

    for jpg in candidates:
        png = BOOKS / (jpg.stem + ".png")

        if not png.is_file():
            print(f"SKIPPED - PNG missing: {jpg.name}")
            continue

        if find_references(jpg.name):
            print(f"SKIPPED - reference detected: {jpg.name}")
            continue

        jpg.unlink()
        deleted += 1
        print(f"DELETED: {jpg.name}")

    print("-" * 60)
    print(f"Deleted JPG/JPEG files: {deleted}")
    print(f"Remaining PNG files: {len(png_files)}")
    print("PNG covers were not modified.")


if __name__ == "__main__":
    main()
