
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import '../models/book_attachment.dart';
import '../services/book_attachment_scan_service.dart';
import '../services/book_attachment_integrity_service.dart';
import '../services/book_attachment_preview_service.dart';
import '../services/github_attachment_upload_service.dart';

class BookAttachmentManagementScreen extends StatefulWidget {
  const BookAttachmentManagementScreen({super.key});

  @override
  State<BookAttachmentManagementScreen> createState() =>
      _BookAttachmentManagementScreenState();
}

class _BookAttachmentManagementScreenState
    extends State<BookAttachmentManagementScreen> {
  final _scanner = BookAttachmentScanService();
  final _integrity = BookAttachmentIntegrityService();
  final _previewService = BookAttachmentPreviewService();
  final _uploader = GitHubAttachmentUploadService();

  final _singleIdController = TextEditingController();

  int _inputMode = 0;

  String? _coverDirectory;
  String? _textDirectory;
  String? _audioDirectory;

  BookAttachmentPreviewResult? _result;
  bool _loading = false;
  String? _error;

  List<String> _selectedBookIds = [];
  bool _uploading = false;
  String _uploadProgressMessage = '';
  final Map<String, String> _uploadStatuses = {};
  final Map<String, String> _uploadedBlobShas = {};

  @override
  void dispose() {
    _singleIdController.dispose();
    _uploader.close();
    super.dispose();
  }

  Future<void> _selectFolder(String type) async {
    final selected = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Select ${type.toUpperCase()} folder',
    );

    if (!mounted || selected == null) return;

    setState(() {
      switch (type) {
        case 'cover':
          _coverDirectory = selected;
          break;
        case 'text':
          _textDirectory = selected;
          break;
        case 'audio':
          _audioDirectory = selected;
          break;
      }
      _result = null;
      _error = null;
      _uploadStatuses.clear();
      _uploadedBlobShas.clear();
      _uploadProgressMessage = '';
    });
  }

  void _clearFolder(String type) {
    setState(() {
      switch (type) {
        case 'cover':
          _coverDirectory = null;
          break;
        case 'text':
          _textDirectory = null;
          break;
        case 'audio':
          _audioDirectory = null;
          break;
      }
      _result = null;
      _error = null;
      _uploadStatuses.clear();
      _uploadedBlobShas.clear();
      _uploadProgressMessage = '';
    });
  }

  String _readSingleId() {
    return _singleIdController.text.trim().toUpperCase();
  }

  Future<void> _runPreview() async {
    final singleId = _readSingleId();

    if (_inputMode == 0 && singleId.isEmpty) {
      setState(() {
        _error = 'Enter a BookID first.';
      });
      return;
    }

    if (_coverDirectory == null &&
        _textDirectory == null &&
        _audioDirectory == null) {
      setState(() {
        _error = 'Select at least one attachment folder. '
            'The other folders are optional.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _result = null;
      _selectedBookIds = [];
      _uploadStatuses.clear();
      _uploadedBlobShas.clear();
      _uploadProgressMessage = '';
    });

    try {
      final books = await CatalogDatabase.instance.getBooks();

      final catalogIds = books
          .map((book) => book.catalogId?.trim().toUpperCase() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet();

      if (_inputMode == 0 && !catalogIds.contains(singleId)) {
        throw Exception(
          'BookID $singleId does not exist in the catalog. '
          'Add the bibliographic record first.',
        );
      }

      // Single mode: scan only the entered BookID.
      // Bulk mode: scan all catalog BookIDs automatically.
      // The scanner matches IDs against filenames, including subfolders.
      final selectedIds = _inputMode == 0
          ? <String>{singleId}
          : catalogIds;

      final scanResult = await _scanner.scanAll(
        coverDirectory: _coverDirectory,
        textDirectory: _textDirectory,
        audiobookDirectory: _audioDirectory,
        bookIds: selectedIds,
      );

      final integrityResult = await _integrity.verifyAll(
        attachments: scanResult.attachments,
      );

      final preview = _previewService.buildPreview(
        scanResult: scanResult,
        integrityResult: integrityResult,
        catalogBookIds: catalogIds.toList(),
        selectedBookIds: _inputMode == 0
            ? [singleId]
            : catalogIds.toList(),
      );

      if (!mounted) return;

      setState(() {
        _result = preview;
        _selectedBookIds = _inputMode == 0
            ? [singleId]
            : catalogIds.toList();
        _selectedBookIds.sort();
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  List<BookAttachment> _getUploadableAttachments() {
    final result = _result;
    if (result == null) return [];

    // Keep eligibility file-specific: one unrelated scan issue or one
    // blocked book must not hide verified attachments from other books.
    final uploadable = <BookAttachment>[];

    for (final book in result.books) {
      if (book.totalFiles == 0) continue;

      final issuePaths = book.issues
          .map((issue) => issue.filePath.replaceAll('\\\\', '/').toLowerCase())
          .toSet();
      final duplicatePaths = book.duplicateFiles
          .map((file) => file.sourcePath.replaceAll('\\\\', '/').toLowerCase())
          .toSet();

      for (final attachment in book.attachments) {
        final path = attachment.sourcePath
            .replaceAll('\\\\', '/')
            .toLowerCase();
        if (issuePaths.contains(path) || duplicatePaths.contains(path)) {
          continue;
        }
        // Attachments in the preview are present only after integrity
        // verification, so the remaining files are safe candidates.
        uploadable.add(attachment);
      }
    }

    return uploadable;
  }

  Future<void> _uploadVerifiedFiles() async {
    if (_uploading) return;

    final attachments = _getUploadableAttachments();
    if (attachments.isEmpty) {
      setState(() {
        _error = 'No verified, non-duplicate attachments are ready to upload. Review the scan results and run the scan again after correcting files.';
      });
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Upload verified attachments?'),
        content: Text(
          'Upload ${attachments.length} verified files to '
          'izadimbi-wq/Aminbookhouse, branch main?\n\n'
          'Existing repository files will never be replaced. '
          'Files with an existing destination will be skipped.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Upload files'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _uploading = true;
      _error = null;
      _uploadProgressMessage = 'Starting secure upload...';
      _uploadStatuses.clear();
      _uploadedBlobShas.clear();
    });

    var succeeded = 0;
    var failed = 0;

    for (final attachment in attachments) {
      if (!mounted) return;

      setState(() {
        _uploadStatuses[attachment.attachmentId] = 'Checking destination...';
        _uploadProgressMessage =
            'Uploading ${succeeded + failed + 1} of ${attachments.length}: '
            '${attachment.fileName}';
      });

      try {
        final uploaded = await _uploader.upload(
          attachment,
          onProgress: (message) {
            if (!mounted) return;
            setState(() {
              _uploadStatuses[attachment.attachmentId] = message;
              _uploadProgressMessage = message;
            });
          },
        );

        succeeded++;
        if (!mounted) return;
        setState(() {
          _uploadedBlobShas[attachment.attachmentId] = uploaded.gitBlobSha;
          _uploadStatuses[attachment.attachmentId] =
              'Uploaded • Git blob ${uploaded.gitBlobSha.substring(0, 7)}';
        });
      } catch (error) {
        failed++;
        if (!mounted) return;
        setState(() {
          _uploadStatuses[attachment.attachmentId] =
              'Not uploaded • ${error.toString().replaceFirst('Exception: ', '')}';
        });
      }
    }

    if (!mounted) return;
    setState(() {
      _uploading = false;
      _uploadProgressMessage =
          'Finished: $succeeded uploaded, $failed not uploaded. '
          'No existing repository file was intentionally replaced.';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$succeeded files uploaded; $failed files not uploaded.',
        ),
      ),
    );
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  Widget _folderSelector({
    required String title,
    required String? path,
    required IconData icon,
    required VoidCallback onSelect,
    required VoidCallback onClear,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icon, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    path ?? 'Not selected — optional',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: path == null ? Colors.grey : Colors.blueGrey,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (path != null)
              IconButton(
                tooltip: 'Clear folder',
                onPressed: _loading || _uploading ? null : onClear,
                icon: const Icon(Icons.close),
              ),
            OutlinedButton(
              onPressed: _loading || _uploading ? null : onSelect,
              child: Text(path == null ? 'Select' : 'Change'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bookIdInput() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Book identification',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(
                  value: 0,
                  label: Text('Single Book'),
                  icon: Icon(Icons.menu_book),
                ),
                ButtonSegment(
                  value: 1,
                  label: Text('Bulk Import'),
                  icon: Icon(Icons.library_books),
                ),
              ],
              selected: {_inputMode},
              onSelectionChanged: _loading || _uploading
                  ? null
                  : (selection) {
                      setState(() {
                        _inputMode = selection.first;
                        _result = null;
                        _error = null;
                      });
                    },
            ),
            const SizedBox(height: 14),
            if (_inputMode == 0)
              TextField(
                controller: _singleIdController,
                enabled: !_loading && !_uploading,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'BookID',
                  hintText: 'Example: UR0001',
                  prefixIcon: Icon(Icons.tag),
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) {
                  setState(() {
                    _result = null;
                    _error = null;
                  });
                },
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.auto_awesome),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Automatic BookID detection is enabled.\n\n'
                        'No BookID entry is required. The program '
                        'matches filenames against existing catalog '
                        'records and processes matching books.',
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 25),
            const SizedBox(height: 7),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 3),
            Text(title, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Color _statusColor(AttachmentPreviewStatus status) {
    switch (status) {
      case AttachmentPreviewStatus.ready:
        return Colors.green;
      case AttachmentPreviewStatus.warning:
        return Colors.orange;
      case AttachmentPreviewStatus.blocked:
        return Colors.red;
    }
  }

  String _statusText(AttachmentPreviewStatus status) {
    switch (status) {
      case AttachmentPreviewStatus.ready:
        return 'Ready';
      case AttachmentPreviewStatus.warning:
        return 'Warning';
      case AttachmentPreviewStatus.blocked:
        return 'Blocked';
    }
  }

  Widget _attachmentList(
    String title,
    List<BookAttachment> attachments,
    IconData icon,
  ) {
    return ExpansionTile(
      leading: Icon(icon),
      title: Text('$title (${attachments.length})'),
      children: attachments.isEmpty
          ? const [
              ListTile(
                dense: true,
                title: Text('No files found — this category is optional.'),
              ),
            ]
          : attachments.map((attachment) {
              return ListTile(
                dense: true,
                title: Text(
                  attachment.fileName,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${_formatSize(attachment.fileSize)}'
                  ' • SHA-256: '
                  '${attachment.sha256 == null ? "Not verified" : "Verified"}'
                  '${_uploadStatuses.containsKey(attachment.attachmentId) ? " • ${_uploadStatuses[attachment.attachmentId]}" : ""}',
                ),
              );
            }).toList(),
    );
  }

  Widget _bookCard(BookAttachmentPreview book) {
    final color = _statusColor(book.status);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 7),
      child: ExpansionTile(
        initiallyExpanded: true,
        leading: Icon(Icons.menu_book, color: color),
        title: Text(
          book.bookId,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${book.totalFiles} files'
          ' • ${_formatSize(book.totalSizeBytes)}'
          ' • ${_statusText(book.status)}',
          style: TextStyle(color: color),
        ),
        children: [
          _attachmentList('Covers', book.covers, Icons.image),
          _attachmentList('Text files', book.texts, Icons.description),
          _attachmentList(
            'Audiobook chapters',
            book.audiobooks,
            Icons.headphones,
          ),
          if (book.hasDuplicates)
            const ListTile(
              leading: Icon(Icons.warning_amber, color: Colors.orange),
              title: Text('Duplicate content detected'),
              subtitle: Text('Review duplicate files before proceeding.'),
            ),
          if (book.issues.isNotEmpty)
            ...book.issues.map(
              (issue) => ListTile(
                leading: const Icon(Icons.error_outline, color: Colors.red),
                title: Text(issue.message),
                subtitle: Text(issue.filePath),
              ),
            ),
          if (book.totalFiles == 0 && book.issues.isEmpty)
            const ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('No attachments found for this BookID.'),
              subtitle: Text(
                'The record is retained in the preview. '
                'No upload will be attempted for it.',
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildResults() {
    final result = _result;
    if (result == null) return const SizedBox.shrink();
    final uploadable = _getUploadableAttachments().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        const Text(
          'Scan Summary',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.35,
          children: [
            _statCard(
              'Selected books',
              '${_selectedBookIds.length}',
              Icons.menu_book,
            ),
            _statCard(
              'Scanned files',
              '${result.totalScanned}',
              Icons.folder_open,
            ),
            _statCard(
              'Verified files',
              '${result.totalVerified}',
              Icons.verified,
            ),
            _statCard('Ready', '${result.readyBooks}', Icons.check_circle),
            _statCard('Warnings', '${result.warningBooks}', Icons.warning),
            _statCard('Blocked', '${result.blockedBooks}', Icons.block),
          ],
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.storage),
            title: const Text('Total verified file size'),
            trailing: Text(
              _formatSize(result.totalSizeBytes),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
        if (result.duplicateGroups.isNotEmpty)
          Card(
            child: ListTile(
              leading: const Icon(Icons.copy, color: Colors.orange),
              title: const Text('Duplicate content groups'),
              trailing: Text('${result.duplicateGroups.length}'),
            ),
          ),
        if (result.globalIssues.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text(
            'Files requiring review',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          ...result.globalIssues.map(
            (issue) => ListTile(
              leading: const Icon(Icons.error_outline, color: Colors.red),
              title: Text(issue.message),
              subtitle: Text(issue.filePath),
            ),
          ),
        ],
        const SizedBox(height: 12),
        const Text(
          'Books and Attachments',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        ...result.books.map(_bookCard),
        const SizedBox(height: 12),
        if (_uploadStatuses.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'GitHub upload results',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(_uploadProgressMessage),
                  if (_uploading) ...[
                    const SizedBox(height: 10),
                    const LinearProgressIndicator(),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    '${_uploadedBlobShas.length} of ${_uploadStatuses.length} files confirmed by GitHub.',
                  ),
                ],
              ),
            ),
          ),
        if (_getUploadableAttachments().isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _uploading ? null : _uploadVerifiedFiles,
              icon: _uploading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_upload_outlined),
              label: Text(
                _uploading
                    ? 'Uploading verified files...'
                    : 'Upload verified files to Android GitHub repository',
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Only verified, non-duplicate files are eligible. Existing repository files are never overwritten. '
            'Files with issues remain excluded without blocking other verified files.',
            style: TextStyle(fontSize: 12),
          ),
        ],
        Card(
          child: ListTile(
            leading: Icon(
              uploadable || _uploadStatuses.isNotEmpty
                  ? Icons.check_circle
                  : Icons.info_outline,
              color: uploadable || _uploadStatuses.isNotEmpty
                  ? Colors.green
                  : Colors.orange,
            ),
            title: Text(
              _uploadStatuses.isNotEmpty
                  ? 'Upload results available'
                  : uploadable
                      ? 'Preview passed — ready to upload'
                      : 'Review required before upload',
            ),
            subtitle: Text(
              _uploadStatuses.isNotEmpty
                  ? 'Per-file GitHub results are shown above. Existing repository files are not overwritten.'
                  : uploadable
                      ? 'Files are verified locally. Nothing is uploaded until you confirm the upload action.'
                      : 'Resolve scan errors or duplicate files before uploading.',
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Attachment Management'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1050),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _bookIdInput(),
                  const SizedBox(height: 20),
                  const Text(
                    'Attachment source folders',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Each folder is optional. Select only the categories '
                    'that have files. Files are matched by BookID in their '
                    'filenames, including files inside subfolders. '
                    'Bulk mode discovers matching catalog IDs automatically.',
                  ),
                  const SizedBox(height: 10),
                  _folderSelector(
                    title: 'Cover files',
                    path: _coverDirectory,
                    icon: Icons.image,
                    onSelect: () => _selectFolder('cover'),
                    onClear: () => _clearFolder('cover'),
                  ),
                  _folderSelector(
                    title: 'Text files',
                    path: _textDirectory,
                    icon: Icons.description,
                    onSelect: () => _selectFolder('text'),
                    onClear: () => _clearFolder('text'),
                  ),
                  _folderSelector(
                    title: 'Audiobook files — multiple chapters supported',
                    path: _audioDirectory,
                    icon: Icons.headphones,
                    onSelect: () => _selectFolder('audio'),
                    onClear: () => _clearFolder('audio'),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _loading || _uploading ? null : _runPreview,
                      icon: _loading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.search),
                      label: Text(
                        _loading
                            ? 'Scanning and verifying...'
                            : 'Scan and Build Preview',
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Card(
                      color: Theme.of(context).colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(_error!),
                      ),
                    ),
                  ],
                  _buildResults(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
