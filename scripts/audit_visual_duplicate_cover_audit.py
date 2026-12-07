
#!/usr/bin/env python3
"""
Aminbookhouse Visual Cover Duplicate Audit

READ ONLY:
- Does not delete, rename, move, or modify any image.
- Compares numeric covers with Book-ID covers.
- Uses SHA256, perceptual difference hash, and normalized pixel difference.
- Writes CSV and JSON reports.
"""

from pathlib import Path
from PIL import Image, ImageChops, ImageStat
import hashlib
import csv
import json
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
COVER_DIR = ROOT / "assets" / "books"
REPORT_DIR = ROOT / "reports" / "cover_audit"

NUMERIC_RE = re.compile(r"^cover_(\d+)\.(jpg|jpeg|png|webp)$", re.I)
BOOK_ID_RE = re.compile(r"^cover_([a-z]{2,3}\d{4})\.(jpg|jpeg|png|webp)$", re.I)

IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp"}


def sha256(path):
    digest = hashlib.sha256()
    with path.open("rb") as file:
        for chunk in iter(lambda: file.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def open_normalized(path, size=(128, 128)):
    with Image.open(path) as image:
        image = image.convert("RGB")
        image.thumbnail(size, Image.Resampling.LANCZOS)

        canvas = Image.new("RGB", size, (255, 255, 255))
        x = (size[0] - image.width) // 2
        y = (size[1] - image.height) // 2
        canvas.paste(image, (x, y))
        return canvas


def difference_hash(path):
    with Image.open(path) as image:
        image = image.convert("L").resize((9, 8), Image.Resampling.LANCZOS)

        pixels = list(image.getdata())
        bits = 0

        for y in range(8):
            for x in range(8):
                left = pixels[y * 9 + x]
                right = pixels[y * 9 + x + 1]
                bits = (bits << 1) | int(left > right)

        return bits


def hamming_distance(first, second):
    return (first ^ second).bit_count()


def pixel_difference(first_path, second_path):
    first = open_normalized(first_path)
    second = open_normalized(second_path)

    difference = ImageChops.difference(first, second)
    return sum(ImageStat.Stat(difference).mean) / 3


def classify(exact, dhash_distance, pixel_mae):
    if exact:
        return "EXACT_BYTE_DUPLICATE"

    if dhash_distance <= 4 and pixel_mae <= 8:
        return "VERY_HIGH_VISUAL_SIMILARITY_REVIEW"

    if dhash_distance <= 10 and pixel_mae <= 20:
        return "POSSIBLE_VISUAL_MATCH_REVIEW"

    return "NO_CLOSE_BOOK_ID_MATCH_KEEP"


def main():
    if not COVER_DIR.exists():
        print(f"ERROR: Cover directory not found: {COVER_DIR}")
        sys.exit(1)

    REPORT_DIR.mkdir(parents=True, exist_ok=True)

    numeric_files = []
    book_id_files = []

    for path in sorted(COVER_DIR.iterdir()):
        if not path.is_file() or path.suffix.lower() not in IMAGE_EXTENSIONS:
            continue

        if NUMERIC_RE.match(path.name):
            numeric_files.append(path)
        elif BOOK_ID_RE.match(path.name):
            book_id_files.append(path)

    print("=" * 65)
    print("AMINBOOKHOUSE VISUAL COVER DUPLICATE AUDIT")
    print(f"Repository: {ROOT}")
    print(f"Cover directory: {COVER_DIR}")
    print(f"Numeric covers: {len(numeric_files)}")
    print(f"Book-ID covers: {len(book_id_files)}")
    print("Mode: READ ONLY")
    print("=" * 65)

    if not numeric_files or not book_id_files:
        print("WARNING: One of the cover groups is empty.")
        sys.exit(0)

    print("Preparing image fingerprints...")

    numeric_data = []
    book_data = []

    for path in numeric_files:
        try:
            numeric_data.append({
                "path": path,
                "sha": sha256(path),
                "dhash": difference_hash(path),
            })
        except Exception as error:
            print(f"Cannot read {path.name}: {error}")

    for path in book_id_files:
        try:
            book_data.append({
                "path": path,
                "sha": sha256(path),
                "dhash": difference_hash(path),
            })
        except Exception as error:
            print(f"Cannot read {path.name}: {error}")

    rows = []
    exact_count = 0
    visual_count = 0
    unmatched_count = 0

    print("Comparing numeric covers with Book-ID covers...")

    for numeric in numeric_data:
        candidates = []

        for book in book_data:
            try:
                dhash_distance = hamming_distance(
                    numeric["dhash"], book["dhash"]
                )

                exact = numeric["sha"] == book["sha"]

                # Skip expensive pixel comparison for clearly unrelated images.
                if exact:
                    pixel_mae = 0.0
                elif dhash_distance <= 16:
                    pixel_mae = pixel_difference(
                        numeric["path"], book["path"]
                    )
                else:
                    continue

                status = classify(
                    exact, dhash_distance, pixel_mae
                )

                candidates.append({
                    "numeric_file": numeric["path"].name,
                    "book_id_file": book["path"].name,
                    "numeric_sha256": numeric["sha"],
                    "book_id_sha256": book["sha"],
                    "dhash_distance": dhash_distance,
                    "pixel_mae": round(pixel_mae, 3),
                    "classification": status,
                })

            except Exception as error:
                print(
                    f"Comparison error: {numeric['path'].name} / "
                    f"{book['path'].name}: {error}"
                )

        candidates.sort(
            key=lambda item: (
                item["dhash_distance"],
                item["pixel_mae"]
            )
        )

        # Keep the best three possible matches for manual inspection.
        selected = candidates[:3]

        if not selected:
            rows.append({
                "numeric_file": numeric["path"].name,
                "book_id_file": "",
                "numeric_sha256": numeric["sha"],
                "book_id_sha256": "",
                "dhash_distance": "",
                "pixel_mae": "",
                "classification": "NO_CLOSE_BOOK_ID_MATCH_KEEP",
            })
            unmatched_count += 1
            continue

        for item in selected:
            rows.append(item)

            if item["classification"] == "EXACT_BYTE_DUPLICATE":
                exact_count += 1
            elif item["classification"] in (
                "VERY_HIGH_VISUAL_SIMILARITY_REVIEW",
                "POSSIBLE_VISUAL_MATCH_REVIEW",
            ):
                visual_count += 1

    csv_path = REPORT_DIR / "visual_duplicate_candidates.csv"
    json_path = REPORT_DIR / "visual_duplicate_candidates.json"

    fieldnames = [
        "numeric_file",
        "book_id_file",
        "numeric_sha256",
        "book_id_sha256",
        "dhash_distance",
        "pixel_mae",
        "classification",
    ]

    with csv_path.open("w", newline="", encoding="utf-8-sig") as file:
        writer = csv.DictWriter(file, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(rows)

    report = {
        "repository": str(ROOT),
        "mode": "READ_ONLY",
        "numeric_cover_count": len(numeric_files),
        "book_id_cover_count": len(book_id_files),
        "exact_duplicate_rows": exact_count,
        "visual_similarity_rows": visual_count,
        "unmatched_numeric_covers": unmatched_count,
        "total_report_rows": len(rows),
        "deletion_performed": False,
        "rename_performed": False,
        "reports": [
            str(csv_path.relative_to(ROOT)),
            str(json_path.relative_to(ROOT)),
        ],
        "results": rows,
    }

    json_path.write_text(
        json.dumps(report, ensure_ascii=False, indent=2),
        encoding="utf-8"
    )

    print("-" * 65)
    print(f"Exact duplicate rows: {exact_count}")
    print(f"Visual similarity review rows: {visual_count}")
    print(f"Unmatched numeric covers: {unmatched_count}")
    print(f"CSV report: {csv_path}")
    print(f"JSON report: {json_path}")
    print("-" * 65)
    print("READ-ONLY AUDIT COMPLETE. NO FILES WERE MODIFIED.")


if __name__ == "__main__":
    main()
