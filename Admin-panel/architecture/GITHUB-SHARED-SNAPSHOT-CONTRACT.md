# Shared Catalog Snapshot Contract — Admin Sync v1

## Purpose and safety boundary

This contract defines the data file that the standalone Android Admin application may use to exchange catalog metadata with the Windows repository. It is deliberately separate from the public Android application's runtime database and from the Windows application's local SQLite database.

**No seed file is a synchronization source.** The canonical snapshot must be generated from the live Windows SQLite database by `CatalogWindowsSyncExportService`. Never infer a Book ID from `id`, `workId`, title, row order, or a similar-looking record.

## Canonical identity

- `catalogId` (Windows SQLite `editions.catalog_id`) is the only cross-client record identity.
- Existing `id` and `workId` values are opaque internal identifiers and must be preserved exactly for existing records.
- A new record must have a validated, unique `catalogId`; it must not silently reuse another record's internal IDs.
- Duplicate or empty `catalogId` values invalidate the entire export. Do not publish a partial snapshot.

## File and compatibility

Target path in each repository:

`assets/data/catalog_windows_sync.json`

The current Windows exporter emits schema version 1:

```json
{
  "schemaVersion": 1,
  "generatedAt": "UTC ISO-8601 timestamp",
  "records": [
    {
      "id": "existing internal edition id",
      "catalogId": "UR0001",
      "workId": "existing work id",
      "languageCode": "ur",
      "languageName": "Urdu",
      "title": "Book title"
    }
  ]
}
```

The full record field set is the one emitted by `CatalogWindowsSyncExportService`. New fields must be additive. A breaking schema change requires a new schema version and coordinated client support before publication.

## Establishing the baseline

1. Create a backup of the live Windows SQLite database before the first export.
2. Run the Windows exporter against that database.
3. Validate non-empty records, unique Book IDs, required fields, and preserved internal IDs.
4. Review record count and a sample of records against the Windows application.
5. Publish the exact same validated snapshot to a dedicated feature branch in both repositories.
6. Do not replace `catalog_seed.json`, `catalog_additions.json`, or the public Android seed assets.
7. Do not publish the existing Android 614-record snapshot as the Windows baseline unless a deliberate, record-by-record reconciliation proves it is the same catalog.

## Two-repository write protocol

GitHub cannot atomically commit two independent repositories. Therefore the admin client must use a recoverable two-phase workflow:

1. Read both target files and retain their current blob SHAs.
2. Confirm both snapshots are byte-equivalent before editing; if they differ, stop and report a baseline conflict.
3. Build one candidate snapshot in memory and validate it completely.
4. Write repository A using its observed SHA (create only if both files are intentionally being initialized).
5. Write repository B using its observed SHA.
6. Report **fully synchronized** only after both writes are confirmed and a fresh read verifies the same content in both repositories.
7. If one write succeeds and the other fails, retain the candidate, both old SHAs, successful commit SHA, and retry state. Report **partial synchronization**, never success.
8. On HTTP 409/422 or SHA mismatch, re-read both files and stop for conflict resolution. Never blindly retry an overwrite.

## Offline queue

- Save a pending change locally with a stable operation ID, target Book ID, base snapshot SHA, and validated field changes.
- Do not apply queued operations to the remote snapshot until their base SHA is still current.
- Replay operations in order; stop on the first conflict and preserve later operations.
- A successful retry must verify both repository copies before removing the queue item.

## Explicit non-goals for v1

- No automatic migration from seed JSON files.
- No fuzzy title matching or internal-ID matching.
- No writes to the public Android application's production branch.
- No automatic merge of pull requests.
- No claim of full online CRUD until the read, create, update, two-repository verification, conflict handling, and offline retry paths are implemented and tested.

## Current status

This document is a safety contract only. The Windows exporter currently creates a local JSON file; it does not publish to GitHub. The Android Admin branch currently has token storage and basic repository access, but its record list and CRUD still use the local SQLite database. End-to-end online synchronization is not implemented yet.
