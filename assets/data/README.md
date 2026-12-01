# Catalog seed provenance

`catalog_seed.json` is a partial catalog extracted from the searchable text in the Esfand 1403 bibliography PDF.

- The reference bibliography reports 607 titles across 27 languages.
- This release contains 597 extracted bibliographic entries from 308 pages that yielded identifiable title entries.
- 58 low-text or non-searchable pages are intentionally deferred to a later catalog update.
- The remaining difference against the reference totals is not filled with guessed records.
- Missing metadata remains null. No cover images or book PDF files are fabricated or inferred from the bibliography text.
- Repeated titles are retained as separate source occurrences because they may represent distinct editions.

The PDF page number is preserved in each record's `sourcePage` field.

## Metadata limits relevant to v0.1.12

The supplied source does not identify separate author or editor values for the 597 extracted records. Those fields exist in the app database for verified future metadata, but are intentionally left empty rather than inferred. Publication place is present for only 14 records (Beirut: 10, Najaf: 2, Tehran: 2); the Countries section reports only these identifiable locations and leaves the other 583 records unassigned. The source bibliography does not include article records.
