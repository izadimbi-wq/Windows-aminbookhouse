
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sqflite/sqflite.dart';

import '../data/catalog_database.dart';

class AndroidSyncResult {
  const AndroidSyncResult({
    required this.added,
    required this.updated,
    required this.deleted,
    required this.version,
    required this.downloadUrl,
    required this.releaseUrl,
    required this.workflowUrl,
  });

  final int added;
  final int updated;
  final int deleted;
  final String version;
  final String downloadUrl;
  final String releaseUrl;
  final String workflowUrl;
}

class GitHubApiException implements Exception {
  const GitHubApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'GitHub error ($statusCode): $message';
}

class AndroidReleaseService {
  AndroidReleaseService._();

  static final AndroidReleaseService instance =
      AndroidReleaseService._();

  static const String _owner = 'izadimbi-wq';
  static const String _repository = 'Aminbookhouse';
  static const String _branch = 'main';

  static const String _snapshotPath =
      'assets/data/catalog_windows_sync.json';

  static const String _tokenStorageKey =
      'aminbookhouse_github_token';

  static const FlutterSecureStorage _secureStorage =
      FlutterSecureStorage();

  String get repositoryFullName => '$_owner/$_repository';

  Future<String?> readSavedToken() {
    return _secureStorage.read(key: _tokenStorageKey);
  }

  Future<void> saveToken(String token) async {
    final value = token.trim();

    if (value.isEmpty) {
      throw const FormatException('GitHub token is empty.');
    }

    await _secureStorage.write(
      key: _tokenStorageKey,
      value: value,
    );
  }

  Future<void> deleteSavedToken() async {
    await _secureStorage.delete(key: _tokenStorageKey);
  }

  Future<String> testConnection(String token) async {
    final repository = await _api(
      'GET',
      '/repos/$_owner/$_repository',
      token,
    );

    final name = repository['full_name'] as String? ??
        repositoryFullName;

    final branch =
        repository['default_branch'] as String? ?? 'unknown';

    if (name.toLowerCase() != repositoryFullName.toLowerCase()) {
      throw StateError(
        'GitHub returned an unexpected repository: $name',
      );
    }

    return '$name — default branch: $branch';
  }

  Future<AndroidSyncResult> synchronizeAndBuild({
    required String token,
    required void Function(String message) onProgress,
  }) async {
    if (token.trim().isEmpty) {
      throw const FormatException('GitHub token is empty.');
    }

    onProgress('Reading the Windows local database...');

    final snapshot = await _createSnapshot();

    final newRecords =
        (snapshot['records'] as List).cast<Map<String, dynamic>>();

    if (newRecords.isEmpty) {
      throw StateError(
        'The local catalog is empty. Nothing can be synchronized.',
      );
    }

    onProgress('Checking the current Android catalog...');

    final remoteFile = await _api(
      'GET',
      '/repos/$_owner/$_repository/contents/$_snapshotPath',
      token,
      query: {'ref': _branch},
      allowNotFound: true,
    );

    final oldRecords = _decodeRemoteRecords(remoteFile);
    final counts = _compareRecords(oldRecords, newRecords);

    onProgress(
      'Preparing ${newRecords.length} bibliography records '
      '(${counts.added} new, ${counts.updated} updated, '
      '${counts.deleted} removed)...',
    );

    final payload = <String, dynamic>{
      'schemaVersion': 1,
      'generatedAt': DateTime.now().toUtc().toIso8601String(),
      'records': newRecords,
    };

    // Publish only the Windows catalog snapshot.
    // Existing Android attachments are not deleted or modified.
    onProgress('Publishing catalog to the Android repository...');

    final encodedContent = base64.encode(
      utf8.encode(
        const JsonEncoder.withIndent('  ').convert(payload),
      ),
    );

    final requestBody = <String, dynamic>{
      'message': 'Synchronize Windows bibliography to Android',
      'content': encodedContent,
      'branch': _branch,
    };

    final currentSha = remoteFile['sha'] as String?;

    if (currentSha != null && currentSha.isNotEmpty) {
      requestBody['sha'] = currentSha;
    }

    final updateResponse = await _api(
      'PUT',
      '/repos/$_owner/$_repository/contents/$_snapshotPath',
      token,
      body: requestBody,
    );

    final commit = updateResponse['commit'];

    if (commit is! Map || commit['sha'] == null) {
      throw StateError(
        'GitHub did not return the synchronization commit.',
      );
    }

    final commitSha = commit['sha'].toString();

    onProgress(
      'Catalog published. Existing Android attachments are preserved. '
      'Waiting for Android build...',
    );

    final workflowRun = await _waitForBuild(
      token: token,
      commitSha: commitSha,
      onProgress: onProgress,
    );

    final versionFile = await _api(
      'GET',
      '/repos/$_owner/$_repository/contents/pubspec.yaml',
      token,
      query: {'ref': _branch},
    );

    final versionYaml = _decodeGitHubFile(versionFile);

    final versionMatch = RegExp(
      r'^version:\s*["'']?([^''"\s]+)',
      multiLine: true,
    ).firstMatch(versionYaml);

    if (versionMatch == null) {
      throw StateError(
        'Could not read the Android version from pubspec.yaml.',
      );
    }

    final versionValue = versionMatch.group(1)!;
    final versionName = versionValue.split('+').first;
    final runNumber = workflowRun['run_number'].toString();
    final releaseTag = 'v$versionName-build$runNumber';

    onProgress('Build successful. Retrieving the APK release link...');

    final release = await _api(
      'GET',
      '/repos/$_owner/$_repository/releases/tags/$releaseTag',
      token,
    );

    final assets = (release['assets'] as List? ?? const [])
        .whereType<Map>()
        .toList();

    Map? apkAsset;

    for (final asset in assets) {
      if (asset['name'] == 'Aminbookhouse.apk') {
        apkAsset = asset;
        break;
      }
    }

    if (apkAsset == null) {
      throw StateError(
        'The release was created, but Aminbookhouse.apk '
        'was not found among its assets.',
      );
    }

    final downloadUrl =
        apkAsset['browser_download_url'] as String?;

    if (downloadUrl == null || downloadUrl.isEmpty) {
      throw StateError('The APK download address is unavailable.');
    }

    onProgress('Android release is ready.');

    return AndroidSyncResult(
      added: counts.added,
      updated: counts.updated,
      deleted: counts.deleted,
      version: '$versionName+$runNumber',
      downloadUrl: downloadUrl,
      releaseUrl: release['html_url'] as String? ?? '',
      workflowUrl: workflowRun['html_url'] as String? ?? '',
    );
  }

  // Ensure optional columns exist before building the snapshot.
  Future<void> _ensureSnapshotColumns(
    DatabaseExecutor db,
  ) async {
    final info = await db.rawQuery(
      'PRAGMA table_info(editions)',
    );

    final existing = info
        .map((row) => row['name'] as String)
        .toSet();

    const optionalColumns = <String, String>{
      'edition': 'TEXT',
      'printing_number': 'TEXT',
      'series': 'TEXT',
      'volume_number': 'TEXT',
      'isbn': 'TEXT',
      'status': 'TEXT',
      'sync_clear_fields': 'TEXT',
      'audiobook_asset_path': 'TEXT',
      'subject_categories': 'TEXT',
    };

    for (final entry in optionalColumns.entries) {
      if (existing.contains(entry.key)) continue;

      await db.execute(
        'ALTER TABLE editions ADD COLUMN '
        '${entry.key} ${entry.value}',
      );
    }
  }

  Future<Map<String, dynamic>> _createSnapshot() async {
    final Database db = await CatalogDatabase.instance.database;

    await _ensureSnapshotColumns(db);

    final rows = await db.rawQuery('''
      SELECT
        e.id,
        e.catalog_id AS catalogId,
        e.work_id AS workId,
        e.language_code AS languageCode,
        COALESCE(NULLIF(TRIM(l.name), ''), e.language_code) AS languageName,
        w.persian_title AS persianTitle,
        e.title,
        e.translator,
        e.author,
        e.editor,
        e.edition,
        e.printing_number AS printingNumber,
        e.series,
        e.volume_number AS volumeNumber,
        e.publisher,
        e.publication_place AS publicationPlace,
        e.publication_year AS publicationYear,
        e.page_count AS pageCount,
        e.source_page AS sourcePage,
        e.isbn AS isbn,
        e.status AS status,
        e.sync_clear_fields AS clearFields,
        e.pdf_asset_path AS pdfAssetPath,
        e.pdf_remote_id AS pdfRemoteId,
        e.cover_image_path AS coverImagePath,
        e.summary_text AS summaryText,
        e.subjects,
        e.subject_categories AS subjectCategories,
        e.hashtags,
        e.audiobook_asset_path AS audiobookAssetPath
      FROM editions e
      LEFT JOIN works w ON w.id = e.work_id
      LEFT JOIN languages l ON l.code = e.language_code
      ORDER BY e.language_code, e.catalog_id
    ''');

    if (rows.isEmpty) {
      throw StateError('No bibliography records were found.');
    }

    final records = <Map<String, dynamic>>[];
    final seenCatalogIds = <String>{};

    for (final row in rows) {
      final catalogId = (row['catalogId'] as String?)?.trim();

      if (catalogId == null || catalogId.isEmpty) {
        throw StateError(
          'A record has no Book ID. '
          'Please correct the local catalog before synchronization.',
        );
      }
      if (!seenCatalogIds.add(catalogId.toUpperCase())) {
        throw StateError('Duplicate Book ID in Windows database: $catalogId');
      }
      final workId = row['workId']?.toString().trim() ?? '';
      final languageCode = row['languageCode']?.toString().trim() ?? '';
      if (workId.isEmpty || languageCode.isEmpty) {
        throw StateError('Record $catalogId is missing its work or language link.');
      }
      final rawStatus = row['status']?.toString().trim().toLowerCase();
      final title = row['title']?.toString().trim() ?? '';

      records.add({
        'id': row['id'],
        'catalogId': catalogId,
        'workId': workId,
        'languageCode': languageCode,
        'languageName': row['languageName'],
        'title': title.isEmpty ? catalogId : title,
        'persianTitle': row['persianTitle'],
        'translator': row['translator'],
        'author': row['author'],
        'editor': row['editor'],
        'edition': row['edition'],
        'printingNumber': row['printingNumber'],
        'series': row['series'],
        'volumeNumber': row['volumeNumber'],
        'publisher': row['publisher'],
        'publicationPlace': row['publicationPlace'],
        'publicationYear': row['publicationYear'],
        'pageCount': row['pageCount'],
        'sourcePage': row['sourcePage'],
        'isbn': row['isbn'],
        // Empty or null means active; only explicit inactive is inactive.
        'status': rawStatus == 'inactive' ? 'inactive' : 'active',
        'clearFields': row['clearFields'],
        'pdfAssetPath': row['pdfAssetPath'],
        'pdfRemoteId': row['pdfRemoteId'],
        'coverImagePath': row['coverImagePath'],
        'summaryText': row['summaryText'],
        'subjects': row['subjects'],
        'subjectCategories': row['subjectCategories'],
        'hashtags': row['hashtags'],
        'audiobookAssetPath': row['audiobookAssetPath'],
      });
    }

    return {
      'schemaVersion': 1,
      'generatedAt': DateTime.now().toUtc().toIso8601String(),
      'records': records,
    };
  }

  List<Map<String, dynamic>> _decodeRemoteRecords(
    Map<String, dynamic> remoteFile,
  ) {
    final content = remoteFile['content'] as String?;

    if (content == null || content.trim().isEmpty) {
      return [];
    }

    final decodedText = _decodeGitHubFile(remoteFile);

    final decodedJson =
        jsonDecode(decodedText) as Map<String, dynamic>;

    final records = decodedJson['records'];

    if (records is! List) return [];

    return records
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList();
  }

  String _decodeGitHubFile(Map<String, dynamic> file) {
    final encoded = (file['content'] as String? ?? '')
        .replaceAll(RegExp(r'\s+'), '');

    if (encoded.isEmpty) return '';

    return utf8.decode(
      base64.decode(base64.normalize(encoded)),
    );
  }

  ({
    int added,
    int updated,
    int deleted,
  }) _compareRecords(
    List<Map<String, dynamic>> oldRecords,
    List<Map<String, dynamic>> newRecords,
  ) {
    final oldById = <String, Map<String, dynamic>>{};
    final newById = <String, Map<String, dynamic>>{};

    for (final record in oldRecords) {
      final id = (record['catalogId'] ?? '').toString().trim();

      if (id.isNotEmpty) {
        oldById[id] = record;
      }
    }

    for (final record in newRecords) {
      final id = (record['catalogId'] ?? '').toString().trim();

      if (id.isNotEmpty) {
        newById[id] = record;
      }
    }

    var added = 0;
    var updated = 0;
    var deleted = 0;

    for (final entry in newById.entries) {
      final previous = oldById[entry.key];

      if (previous == null) {
        added++;
      } else if (_canonicalJson(previous) !=
          _canonicalJson(entry.value)) {
        updated++;
      }
    }

    for (final id in oldById.keys) {
      if (!newById.containsKey(id)) {
        deleted++;
      }
    }

    return (
      added: added,
      updated: updated,
      deleted: deleted,
    );
  }

  String _canonicalJson(Object? value) {
    return jsonEncode(_sortJson(value));
  }

  Object? _sortJson(Object? value) {
    if (value is Map) {
      final keys = value.keys.map((key) => key.toString()).toList()
        ..sort();

      return {
        for (final key in keys) key: _sortJson(value[key]),
      };
    }

    if (value is List) {
      return value.map(_sortJson).toList();
    }

    return value;
  }

  Future<Map<String, dynamic>> _waitForBuild({
    required String token,
    required String commitSha,
    required void Function(String message) onProgress,
  }) async {
    for (var attempt = 0; attempt < 75; attempt++) {
      final response = await _api(
        'GET',
        '/repos/$_owner/$_repository/actions/workflows/android_release.yml/runs',
        token,
        query: {
          'head_sha': commitSha,
          'event': 'push',
          'per_page': '10',
        },
      );

      final runs = (response['workflow_runs'] as List? ?? const [])
          .whereType<Map>()
          .map((run) => Map<String, dynamic>.from(run))
          .toList();

      Map<String, dynamic>? matchingRun;

      for (final run in runs) {
        if (run['head_sha'] == commitSha) {
          matchingRun = run;
          break;
        }
      }

      if (matchingRun != null) {
        final status = matchingRun['status']?.toString() ?? '';
        final runNumber =
            matchingRun['run_number']?.toString() ?? '';

        onProgress(
          'Android build $runNumber: '
          '${status.isEmpty ? "checking" : status}...',
        );

        if (status == 'completed') {
          final conclusion =
              matchingRun['conclusion']?.toString() ?? '';

          if (conclusion != 'success') {
            final runUrl =
                matchingRun['html_url']?.toString() ?? '';

            throw StateError(
              'Android build failed ($conclusion). '
              'Workflow: $runUrl',
            );
          }

          return matchingRun;
        }
      } else {
        onProgress('Waiting for GitHub Actions to start...');
      }

      await Future.delayed(const Duration(seconds: 8));
    }

    throw StateError(
      'The Android build did not finish within the waiting period. '
      'Please check the Actions page in GitHub.',
    );
  }

  Future<Map<String, dynamic>> _api(
    String method,
    String path,
    String token, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
    bool allowNotFound = false,
  }) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 25);

    try {
      final uri = Uri.https(
        'api.github.com',
        path,
        query,
      );

      final request = await client.openUrl(method, uri);

      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/vnd.github+json',
      );

      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer ${token.trim()}',
      );

      request.headers.set(
        'X-GitHub-Api-Version',
        '2022-11-28',
      );

      request.headers.set(
        HttpHeaders.userAgentHeader,
        'Aminbookhouse-Windows-Admin',
      );

      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }

      final response = await request
          .close()
          .timeout(const Duration(seconds: 45));

      final responseText = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 45));

      if (allowNotFound && response.statusCode == 404) {
        return <String, dynamic>{};
      }

      dynamic decoded;

      if (responseText.trim().isNotEmpty) {
        try {
          decoded = jsonDecode(responseText);
        } catch (_) {
          decoded = {'message': responseText};
        }
      } else {
        decoded = <String, dynamic>{};
      }

      if (response.statusCode < 200 ||
          response.statusCode >= 300) {
        final message = decoded is Map
            ? decoded['message']?.toString() ?? responseText
            : responseText;

        throw GitHubApiException(
          response.statusCode,
          message,
        );
      }

      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }

      throw StateError(
        'Unexpected response from GitHub for $path.',
      );
    } on SocketException {
      throw StateError(
        'Could not connect to GitHub. Check the internet connection.',
      );
    } on TimeoutException {
      throw StateError(
        'GitHub did not respond in time. Please try again.',
      );
    } finally {
      client.close(force: true);
    }
  }
}
