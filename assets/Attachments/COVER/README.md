# Book cover assets

This release contains verified-to-source-page cover photographs extracted from the supplied bibliography PDF. The catalog seed stores each matched image path in the corresponding edition record.

567 of 597 catalog records currently have an associated cover image. The remaining 30 records intentionally keep `coverImagePath` null because the source-page match was ambiguous or no confident match was available. Do not assign a visually similar or unrelated cover.

New covers should be added only after confirming the exact title and edition, then updating `assets/data/catalog_seed.json`. The app displays a consistent placeholder whenever no verified image is available.
