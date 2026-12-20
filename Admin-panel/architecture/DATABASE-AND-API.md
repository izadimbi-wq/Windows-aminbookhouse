
# Aminbookhouse Central Administration
## Database and API Architecture — Draft 1.0

### 1. Purpose

This document defines the central data architecture for the independent Aminbookhouse Administration Panel.

The central system will eventually serve:
- Windows Desktop Application
- Android Application
- Independent Web Administration Panel

The existing applications must remain operational until migration and synchronization are fully tested.

### 2. Existing Database — Verified Baseline

The current Windows application uses SQLite.

Current Windows database version in this feature branch:
17

Current Android database version in this feature branch:
16

Existing main tables:
- languages
- works
- editions

Important existing fields in editions:
- id
- catalog_id
- work_id
- language_code
- title
- translator
- author
- editor
- edition
- printing_number
- series
- volume_number
- publisher
- publication_place
- publication_year
- page_count
- source_page
- pdf_asset_path
- pdf_remote_id
- cover_image_path
- summary_text
- subjects
- audiobook_asset_path

### 3. Identifier Preservation — Critical

The following identifiers are independent and must never be confused.

1. Record ID:
   Existing editions.id

2. Book ID:
   Existing editions.catalog_id

3. Work ID:
   Existing editions.work_id

Rules:
- Never regenerate existing identifiers.
- Never renumber existing Book IDs.
- Never replace Record IDs.
- Never merge records simply because their titles are similar.
- Preserve all existing relationships.
- New records must receive unique identifiers.
- All imports must preserve existing identifiers whenever a match is established.

### 4. Proposed Central Database

Recommended database engine:
PostgreSQL

Proposed tables:

#### languages
- id
- code
- name
- is_active
- created_at
- updated_at

#### works
- id
- persian_title
- created_at
- updated_at

#### editions
- id
- catalog_id
- work_id
- language_code
- title
- original_title
- translator
- author
- editor
- edition
- printing_number
- series
- volume_number
- publisher
- publication_place
- publication_year
- page_count
- source_page
- pdf_asset_path
- pdf_remote_id
- cover_image_path
- summary_text
- subjects
- audiobook_asset_path
- created_at
- updated_at
- deleted_at

Constraints:
- id must be unique.
- catalog_id must be unique when present.
- work_id references works.id.
- language_code references languages.code.

Existing identifier values must be imported unchanged.

#### subjects
- id
- name
- normalized_name
- language_code
- created_at
- updated_at

#### hashtags
- id
- name
- normalized_name
- created_at
- updated_at

#### edition_subjects
- id
- edition_id
- subject_id

#### edition_hashtags
- id
- edition_id
- hashtag_id

#### documents
- id
- edition_id
- document_type
- language_code
- storage_path
- original_filename
- file_size
- checksum
- created_at
- updated_at

Document types:
- PDF
- Cover
- Audiobook
- Other

#### admin_users
- id
- username
- email
- password_hash
- is_active
- created_at
- updated_at

#### roles
- id
- name
- description

#### user_roles
- user_id
- role_id

#### activity_logs
- id
- user_id
- action
- entity_type
- entity_id
- old_values
- new_values
- created_at

#### sync_state
- id
- client_id
- client_type
- last_sync_at
- last_successful_sync_at
- sync_status

### 5. API Architecture

Proposed backend:
FastAPI

API prefix:
/api/v1

Initial endpoints:

#### Authentication
POST /api/v1/auth/login
POST /api/v1/auth/refresh
POST /api/v1/auth/logout

#### Books
GET /api/v1/books
GET /api/v1/books/{record_id}
POST /api/v1/books
PUT /api/v1/books/{record_id}
DELETE /api/v1/books/{record_id}

#### Subjects
GET /api/v1/subjects
POST /api/v1/subjects
PUT /api/v1/subjects/{id}
DELETE /api/v1/subjects/{id}

#### Hashtags
GET /api/v1/hashtags
POST /api/v1/hashtags
PUT /api/v1/hashtags/{id}
DELETE /api/v1/hashtags/{id}

#### Languages
GET /api/v1/languages
POST /api/v1/languages
PUT /api/v1/languages/{code}

#### Documents
GET /api/v1/documents
POST /api/v1/documents/upload
GET /api/v1/documents/{id}
DELETE /api/v1/documents/{id}

#### Administration
GET /api/v1/admin/users
GET /api/v1/admin/activity-logs
GET /api/v1/admin/system-status

#### Synchronization
GET /api/v1/sync/status
POST /api/v1/sync/pull
POST /api/v1/sync/push

### 6. Data Integrity

Every modification must:
- Be validated by the backend.
- Be recorded in activity_logs.
- Preserve existing identifiers.
- Support transaction rollback.
- Validate relationships before deletion.
- Prevent accidental deletion of linked documents.
- Record timestamps.

Deletion should initially use soft-delete.

### 7. Import and Export

The administration panel must eventually support:

- Excel import
- Excel export
- PDF reports
- Database backup
- Database restore
- Bulk metadata updates

Import matching rule:
1. Book ID (`catalog_id`) is the sole import identity.
2. Preserve the existing internal Record ID (`editions.id`) when Book ID matches.
3. Never match or overwrite records based only on title similarity.

A title match alone must never automatically overwrite an existing record.

### 8. Security

- Passwords must be securely hashed.
- API access must require authentication.
- Role-based permissions are required.
- File uploads must be validated.
- Database credentials must never be stored in client applications.
- All production traffic must use HTTPS.
- Administrative actions must be logged.

### 9. Migration Strategy

Migration must happen in controlled stages:

1. Create central database.
2. Create and test API.
3. Export a backup of the existing Windows database.
4. Import a copy into the central database.
5. Compare record counts and identifiers.
6. Verify documents and relationships.
7. Test administration operations.
8. Connect Windows client.
9. Connect Android client.
10. Enable synchronization only after successful testing.

The original SQLite database must remain untouched until migration is verified.

### 10. Current Implementation Status

This document is an architecture specification.

It does not:
- Modify the Windows application.
- Modify the Android application.
- Change the current SQLite database.
- Start automatic synchronization.
- Delete or renumber existing records.

Implementation will proceed in separate, testable stages.

