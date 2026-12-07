
#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
Aminbookhouse - Safe PNG-only duplicate cover audit

Default:
    Read-only audit. No files are deleted.

Actual deletion (only after reviewing the report):
    python scripts/audit_visual_duplicate_cover_audit.py --apply

A JPG is eligible for deletion only when:
1. A PNG with the exact same filename stem exists.
2. Both images have the same dimensions.
3. Their decoded RGB pixel content is exactly identical.
4. No repository text file references the JPG filename.

All uncertain files are preserved.
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageOps

ROOT = Path(__file__).resolve().parents[1]
BOOKS = ROOT / "assets" / "books"
REPORT_DIR = ROOT / "reports" / "cover_audit"
REPORT_FILE = REPORT_DIR / "cover_cleanup_audit.txt"

TEXT_EXTENSIONS = {
    ".json", ".dart", ".yaml", ".yml", ".md",
    ".txt", ".csv", ".xml", ".py", ".sql"
}

JPG_EXTENSIONS = {".jpg", ".jpeg"}

IGNORED_DIRS = {
    ".git", "build", ".dart_tool", ".gradle",
    "node_modules", "__pycache__", ".idea"
}


def image_is_identical(jpg_path: Path, png_path: Path) -> bool:
    """Compare decoded image pixels conservatively."""
    try:
        with Image.open(jpg_path) as jpg_image:
            jpg = ImageOps.exif_transpose(jpg_image).convert("RGB")
            jpg.load()

        with Image.open(png_path) as png_image:
            png = ImageOps.exif_transpose(png_image).convert("RGB")
            png.load()

        if jpg.size != png.size:
            return False

        difference = ImageChops.difference(jpg, png)
        return difference.getbbox() is None

    except Exception as exc:
        print(f"IMAGE CHECK ERROR: {jpg_path.name}: {exc}")
        return False


def find_references(filename: str) -> list[str]:
    """Find explicit references to a JPG filename in repository text files."""
    references = []
    target = filename.casefold()

    for path in ROOT.rglob("*"):
        if not path.is_file():
            continue

        if any(part in IGNORED_DIRS for part in path.parts):
            continue

        if path.suffix.lower() not in TEXT_EXTENSIONS:
            continue

        # Ignore generated audit reports.
        try:
            path.relative_to(REPORT_DIR)
            continue
        except ValueError:
            pass

        try:
            content = path.read_text(
                encoding="utf-8",
                errors="ignore"
            )
            if target in content.casefold():
                references.append(str(path.relative_to(ROOT)))
        except OSError:
            continue

    return references


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Safely audit duplicate JPG/PNG book covers."
    )
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Delete only verified, unreferenced JPG duplicates."
    )
    args = parser.parse_args()

    if not BOOKS.is_dir():
        print(f"ERROR: Cover directory not found: {BOOKS}")
        return 1

    REPORT_DIR.mkdir(parents=True, exist_ok=True)

    png_by_stem = {
        path.stem.casefold(): path
        for path in BOOKS.iterdir()
        if path.is_file() and path.suffix.lower() == ".png"
    }

    jpg_files = sorted(
        path for path in BOOKS.iterdir()
        if path.is_file() and path.suffix.lower() in JPG_EXTENSIONS
    )

    candidates = []
    preserved = []
    report_lines = []

    def log(message: str) -> None:
        print(message)
        report_lines.append(message)

    log("=" * 68)
    log("AMINBOOKHOUSE - SAFE PNG COVER AUDIT")
    log(f"Repository: {ROOT}")
    log(f"PNG files kept: {len(png_by_stem)}")
    log(f"JPG/JPEG files checked: {len(jpg_files)}")
    log(f"Mode: {'APPLY' if args.apply else 'DRY RUN - NO DELETION'}")
    log("=" * 68)

    for jpg in jpg_files:
        png = png_by_stem.get(jpg.stem.casefold())

        if png is None:
            log(f"PRESERVE - matching PNG not found: {jpg.name}")
            preserved.append(jpg)
            continue

        if not image_is_identical(jpg, png):
            log(f"PRESERVE - image content differs or cannot be verified: {jpg.name}")
            preserved.append(jpg)
            continue

        references = find_references(jpg.name)

        if references:
            log(f"PRESERVE - JPG is referenced: {jpg.name}")
            for reference in references:
                log(f"    Reference: {reference}")
            preserved.append(jpg)
            continue

        candidates.append(jpg)
        log(f"VERIFIED DUPLICATE: {jpg.name} -> KEEP {png.name}")

    log("-" * 68)
    log(f"Verified JPG deletion candidates: {len(candidates)}")
    log(f"Preserved JPG/JPEG files: {len(preserved)}")

    deleted = 0

    if not args.apply:
        log("DRY RUN ONLY. No files were deleted.")
    else:
        for jpg in candidates:
            png = png_by_stem.get(jpg.stem.casefold())

            # Recheck all safety conditions immediately before deletion.
            if not jpg.is_file() or png is None or not png.is_file():
                log(f"SKIPPED - file missing: {jpg.name}")
                continue

            if not image_is_identical(jpg, png):
                log(f"SKIPPED - image verification changed: {jpg.name}")
                continue

            if find_references(jpg.name):
                log(f"SKIPPED - reference detected: {jpg.name}")
                continue

            try:
                jpg.unlink()
                deleted += 1
                log(f"DELETED: {jpg.name}")
            except OSError as exc:
                log(f"DELETE ERROR: {jpg.name}: {exc}")

        log("-" * 68)
        log(f"Deleted JPG/JPEG files: {deleted}")

    log("PNG files were not modified.")
    log("Catalog, database, PDF, audio and Android sync files were not modified.")

    REPORT_FILE.write_text(
        "\n".join(report_lines) + "\n",
        encoding="utf-8"
    )

    log(f"Report saved: {REPORT_FILE.relative_to(ROOT)}")

    return 0


if __name__ == "__main__":
    sys.exit(main())
