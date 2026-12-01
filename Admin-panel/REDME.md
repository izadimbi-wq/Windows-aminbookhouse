
# Aminbookhouse Admin Panel

Independent administration platform for Aminbookhouse.

## Phase 1 — Foundation

This folder contains the first standalone web interface prototype.

The prototype is intentionally separate from the Flutter Windows application.
It does not connect to the production database and does not perform real
catalog changes.

## Planned architecture

- Admin Web Panel: independent browser-based management interface
- Backend API: secure application service
- Central Database: authoritative catalog data
- Windows Client: API-connected desktop application
- Android Client: API-connected mobile application

## Planned management modules

1. Books and Records
2. Subjects and Hashtags
3. Languages
4. Files and Documents
5. Users and Permissions
6. Backup and Restore
7. Activity Logs
8. System Settings

## Data integrity rules

- Never renumber or regenerate existing Book ID values.
- Never renumber or regenerate existing Record ID values.
- Keep Book ID and Record ID as separate fields.
- Preserve existing catalog records during migration.
- Do not overwrite production data without a verified backup.
- Use explicit audit records for administrative changes.

## Security requirements for the backend phase

- Server-side authentication; no passwords stored in frontend code.
- Role-based authorization.
- HTTPS-only API access.
- Secure password hashing and session management.
- Input validation and rate limiting.
- Audit logs for sensitive operations.
- Database backups before migrations.
- No production credentials in source control.

## Next implementation phase

Build the backend API and central database schema.
The API must support safe catalog synchronization and preserve
the existing identifiers used by the Windows and Android applications.

## Current status

Phase 1: Interface foundation only.
Production database connection: Not implemented.
Authentication: Not implemented.
Catalog editing: Not implemented.
