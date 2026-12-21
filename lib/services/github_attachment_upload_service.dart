import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/book_attachment.dart';

class AttachmentUploadException implements Exception {
  const AttachmentUploadException(this.message);
  final String message;
  @override
  String toString() => message;
}

class AttachmentUploadResult {
  const AttachmentUploadResult({required this.repositoryPath, required this.gitBlobSha, required this.fileSize});
  final String repositoryPath;
  final String gitBlobSha;
  final int fileSize;
}

/// Uploads one attachment without overwriting existing repository files.
class GitHubAttachmentUploadService {
  GitHubAttachmentUploadService({HttpClient? httpClient, FlutterSecureStorage? secureStorage})
      : _httpClient = httpClient ?? HttpClient(),
        _secureStorage = secureStorage ?? const FlutterSecureStorage();

  static const String _owner = 'izadimbi-wq';
  static const String _repository = 'Aminbookhouse';
  static const String _branch = 'main';
  static const String _tokenStorageKey = 'aminbookhouse_github_token';
  static const int _maximumFileSize = 50 * 1024 * 1024;

  final HttpClient _httpClient;
  final FlutterSecureStorage _secureStorage;

  Future<AttachmentUploadResult> upload(BookAttachment attachment, {void Function(String message)? onProgress}) async {
    final token = (await _secureStorage.read(key: _tokenStorageKey))?.trim();
    if (token == null || token.isEmpty) {
      throw const AttachmentUploadException('GitHub token is not configured. Configure it in Android Release settings.');
    }

    final repositoryPath = _validateRepositoryPath(attachment);
    final source = File(attachment.sourcePath);
    if (!await source.exists()) throw const AttachmentUploadException('The selected local attachment no longer exists.');

    final sizeBeforeRead = await source.length();
    if (sizeBeforeRead <= 0) throw const AttachmentUploadException('Empty attachment files cannot be uploaded.');
    if (sizeBeforeRead > _maximumFileSize) throw const AttachmentUploadException('The file exceeds GitHub Contents API limit (50 MB).');
    if (sizeBeforeRead != attachment.fileSize) throw const AttachmentUploadException('The local file changed after scanning. Scan the folders again.');

    final apiPath = '/repos/$_owner/$_repository/contents/$repositoryPath';

    onProgress?.call('Checking whether the destination already exists...');
    final existing = await _request(method: 'GET', path: apiPath, token: token, query: {'ref': _branch}, allowNotFound: true);
    if (existing != null) throw AttachmentUploadException('Upload blocked: $repositoryPath already exists. No existing file was replaced.');

    onProgress?.call('Checking file integrity without loading it all into memory...');
    final actualDigest = await sha256.bind(source.openRead()).first;
    if (actualDigest.toString() != attachment.sha256) {
      throw const AttachmentUploadException(
        'File content changed after integrity verification, or its checksum is missing. Upload was cancelled.',
      );
    }
    if (await source.length() != sizeBeforeRead) {
      throw const AttachmentUploadException('The local file changed during verification. Upload was cancelled.');
    }

    onProgress?.call('Streaming $repositoryPath to GitHub...');
    final response = await _uploadFileAsBase64Json(
      path: apiPath,
      token: token,
      source: source,
      message: 'Add attachment ${attachment.normalizedBookId}: ${attachment.fileName}',
    );
    final data = response['content'];
    final blobSha = data is Map<String, dynamic> ? data['sha']?.toString() : null;
    if (blobSha == null || blobSha.isEmpty) {
      throw const AttachmentUploadException('GitHub did not return the uploaded file SHA. Verify the repository before retrying.');
    }

    onProgress?.call('GitHub confirmed the upload.');
    return AttachmentUploadResult(repositoryPath: repositoryPath, gitBlobSha: blobSha, fileSize: sizeBeforeRead);
  }

  /// Streams base64 directly from disk. This avoids holding the raw file,
  /// its base64 copy, and a JSON-encoded copy in RAM at the same time.
  Future<Map<String, dynamic>> _uploadFileAsBase64Json({
    required String path,
    required String token,
    required File source,
    required String message,
  }) async {
    final uri = Uri.https('api.github.com', path);
    try {
      final request = await _httpClient.openUrl('PUT', uri)
          .timeout(const Duration(seconds: 30));
      request.headers
        ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json')
        ..set(HttpHeaders.authorizationHeader, 'Bearer $token')
        ..set('X-GitHub-Api-Version', '2022-11-28')
        ..set(HttpHeaders.userAgentHeader, 'Aminbookhouse-Windows-Admin')
        ..contentType = ContentType.json;

      request.write('{"message":${jsonEncode(message)},"content":"');
      await request.addStream(
        utf8.encoder.bind(base64.encoder.bind(source.openRead())),
      );
      request.write('","branch":${jsonEncode(_branch)}}');

      final response = await request.close().timeout(const Duration(minutes: 3));
      final responseText = await utf8.decoder.bind(response).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        var detail = responseText;
        try {
          final decoded = jsonDecode(responseText);
          if (decoded is Map<String, dynamic>) {
            detail = decoded['message']?.toString() ?? responseText;
          }
        } catch (_) {}
        throw AttachmentUploadException(
          'GitHub upload failed (${response.statusCode}): $detail',
        );
      }
      final decoded = jsonDecode(responseText);
      if (decoded is! Map<String, dynamic>) {
        throw const AttachmentUploadException('GitHub returned an unexpected upload response.');
      }
      return decoded;
    } on SocketException {
      throw const AttachmentUploadException('Could not connect to GitHub. Check the internet connection.');
    } on HttpException catch (error) {
      throw AttachmentUploadException('GitHub connection error: $error');
    }
  }

  String _validateRepositoryPath(BookAttachment attachment) =>
      validateAttachmentRepositoryPath(attachment);

  Future<Map<String, dynamic>?> _request({
    required String method,
    required String path,
    required String token,
    Map<String, String>? query,
    Map<String, dynamic>? body,
    bool allowNotFound = false,
  }) async {
    final uri = Uri.https('api.github.com', path, query);
    try {
      final request = await _httpClient.openUrl(method, uri).timeout(const Duration(seconds: 30));
      request.headers
        ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json')
        ..set(HttpHeaders.authorizationHeader, 'Bearer $token')
        ..set('X-GitHub-Api-Version', '2022-11-28')
        ..set(HttpHeaders.userAgentHeader, 'Aminbookhouse-Windows-Admin');
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }
      final response = await request.close().timeout(const Duration(minutes: 2));
      final responseText = await utf8.decoder.bind(response).join();
      if (allowNotFound && response.statusCode == HttpStatus.notFound) return null;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        var detail = responseText;
        try {
          final decoded = jsonDecode(responseText);
          if (decoded is Map<String, dynamic>) detail = decoded['message']?.toString() ?? responseText;
        } catch (_) {}
        throw AttachmentUploadException('GitHub request failed (${response.statusCode}): $detail');
      }
      if (responseText.isEmpty) return <String, dynamic>{};
      final decoded = jsonDecode(responseText);
      if (decoded is! Map<String, dynamic>) throw const AttachmentUploadException('GitHub returned an unexpected response.');
      return decoded;
    } on SocketException {
      throw const AttachmentUploadException('Could not connect to GitHub. Check the internet connection.');
    } on HttpException catch (error) {
      throw AttachmentUploadException('GitHub connection error: $error');
    }
  }

  void close() => _httpClient.close(force: true);
}

/// Validates a repository destination independently so it can be unit-tested.
String validateAttachmentRepositoryPath(BookAttachment attachment) {
  final path = attachment.repositoryPath.replaceAll('\\', '/');
  const roots = [
    'assets/Attachments/COVER/',
    'assets/Attachments/TEXT/',
    'assets/Attachments/AUDIOBOOK/',
  ];
  final parts = path.split('/');
  if (!roots.any(path.startsWith) ||
      path.endsWith('/') ||
      parts.length != 4 ||
      parts.any((part) => part.isEmpty || part == '.' || part == '..') ||
      parts.last != attachment.fileName ||
      attachment.fileName.contains('/') ||
      attachment.fileName.contains('\\')) {
    throw const AttachmentUploadException(
      'Invalid destination. Only files directly inside COVER, TEXT, or AUDIOBOOK are allowed.',
    );
  }
  if (!path.startsWith('assets/Attachments/${attachment.type.key}/')) {
    throw const AttachmentUploadException(
      'Attachment type does not match its repository folder.',
    );
  }
  return path;
}



/// Confirms the bytes still match the SHA-256 recorded during scanning.
bool attachmentBytesMatchVerifiedChecksum(
  BookAttachment attachment,
  List<int> bytes,
) {
  final expectedSha256 = attachment.sha256;
  if (expectedSha256 == null || expectedSha256.isEmpty) return false;
  return sha256.convert(bytes).toString() == expectedSha256;
}
