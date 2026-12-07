
#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""Read-only perceptual audit of matching JPG and PNG book covers."""

from pathlib import Path
from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parents[1]
BOOKS = ROOT / "assets" / "books"
REPORT_DIR = ROOT / "reports" / "cover_audit"
REPORT_FILE = REPORT_DIR / "cover_cleanup_audit.txt"

JPG_EXTENSIONS = {".jpg", ".jpeg"}
IGNORED = {".git", "build", ".dart_tool", ".gradle",
           "node_modules", "__pycache__", ".idea"}

DHASH_LIMIT = 5
AHASH_LIMIT = 7


def hashes(path):
    with Image.open(path) as source:
        image = ImageOps.exif_transpose(source).convert("L")
        dimensions = image.size

        small = image.resize((9, 8), Image.Resampling.LANCZOS)
        pixels = list(small.getdata())
        dhash = 0
        for y in range(8):
            for x in range(8):
                dhash = (dhash << 1) | int(
                    pixels[y * 9 + x] > pixels[y * 9 + x + 1]
                )

        small = image.resize((8, 8), Image.Resampling.LANCZOS)
        pixels = list(small.getdata())
        average = sum(pixels) / 64
        ahash = 0
        for value in pixels:
            ahash = (ahash << 1) | int(value >= average)

        return dhash, ahash, dimensions


def bit_distance(a, b):
    return (a ^ b).bit_count()


def references(filename):
    extensions = {
        ".json", ".dart", ".yaml", ".yml", ".md",
        ".txt", ".csv", ".xml", ".py", ".sql"
    }
    found = []

    for path in ROOT.rglob("*"):
        if not path.is_file() or path.suffix.lower() not in extensions:
            continue
        if any(part in IGNORED for part in path.parts):
            continue

        try:
            path.relative_to(REPORT_DIR)
            continue
        except ValueError:
            pass

        try:
            if filename.casefold() in path.read_text(
                encoding="utf-8", errors="ignore"
            ).casefold():
                found.append(str(path.relative_to(ROOT)))
        except OSError:
            pass

    return found


def main():
    if not BOOKS.is_dir():
        raise SystemExit(f"Cover directory missing: {BOOKS}")

    REPORT_DIR.mkdir(parents=True, exist_ok=True)

    pngs = {
        p.stem.casefold(): p
        for p in BOOKS.iterdir()
        if p.is_file() and p.suffix.lower() == ".png"
    }

    jpgs = sorted(
        p for p in BOOKS.iterdir()
        if p.is_file() and p.suffix.lower() in JPG_EXTENSIONS
    )

    report = []

    def log(message):
        print(message)
        report.append(message)

    log("=" * 68)
    log("AMINBOOKHOUSE VISUAL COVER DUPLICATE AUDIT")
    log(f"PNG files retained: {len(pngs)}")
    log(f"JPG/JPEG files checked: {len(jpgs)}")
    log("READ ONLY - NO FILES WILL BE DELETED")
    log("=" * 68)

    similar = 0
    preserved = 0
    errors = 0

    for jpg in jpgs:
        png = pngs.get(jpg.stem.casefold())

        if png is None:
            log(f"KEEP - no matching PNG: {jpg.name}")
            preserved += 1
            continue

        try:
            jd, ja, js = hashes(jpg)
            pd, pa, ps = hashes(png)
        except Exception as exc:
            log(f"KEEP - cannot verify {jpg.name}: {exc}")
            errors += 1
            continue

        dd = bit_distance(jd, pd)
        ad = bit_distance(ja, pa)

        if dd <= DHASH_LIMIT and ad <= AHASH_LIMIT:
            similar += 1
            log(
                f"VISUALLY SIMILAR: {jpg.name} <-> {png.name} | "
                f"dHash={dd}/64 | aHash={ad}/64 | "
                f"same_dimensions={js == ps}"
            )

            refs = references(jpg.name)
            if refs:
                for ref in refs:
                    log(f"    JPG reference: {ref}")
            else:
                log("    No explicit JPG filename reference found.")

            log("    KEEP BOTH pending manual confirmation.")
        else:
            preserved += 1
            log(
                f"KEEP - not confirmed similar: {jpg.name} | "
                f"dHash={dd}/64 | aHash={ad}/64"
            )

    log("-" * 68)
    log(f"Visually similar JPG/PNG pairs: {similar}")
    log(f"Other JPG files preserved: {preserved}")
    log(f"Image-check errors: {errors}")
    log("ZERO FILES DELETED.")
    log("Catalog, database, PDF, audio and Android sync untouched.")

    REPORT_FILE.write_text(
        "\n".join(report) + "\n",
        encoding="utf-8"
    )
    print(f"Report saved: {REPORT_FILE.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
