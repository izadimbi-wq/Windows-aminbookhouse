
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import '../models/book_attachment.dart';
import '../services/book_attachment_scan_service.dart';
import '../services/book_attachment_integrity_service.dart';
import '../services/book_attachment_preview_service.dart';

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

  String? _coverDirectory;
  String? _textDirectory;
  String? _audioDirectory;

  BookAttachmentPreviewResult? _result;

  bool _loading = false;
  String? _error;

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
    });
  }

  Future<void> _runPreview() async {
    if (_coverDirectory == null ||
        _textDirectory == null ||
        _audioDirectory == null) {
      setState(() {
        _error = 'Please select all three attachment folders.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });

    try {
      final books = await CatalogDatabase.instance.getBooks();

      final bookIds = books
          .map((book) => book.catalogId ?? '')
          .where((id) => id.trim().isNotEmpty)
          .toSet();

      if (bookIds.isEmpty) {
        throw Exception(
          'No catalog Book IDs were found in the database.',
        );
      }

      final scanResult = await _scanner.scanAll(
        coverDirectory: _coverDirectory!,
        textDirectory: _textDirectory!,
        audiobookDirectory: _audioDirectory!,
        bookIds: bookIds,
      );

      final integrityResult = await _integrity.verifyAll(
        attachments: scanResult.attachments,
      );

      final preview = _previewService.buildPreview(
        scanResult: scanResult,
        integrityResult: integrityResult,
        catalogBookIds: bookIds,
      );

      if (!mounted) return;

      setState(() {
        _result = preview;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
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
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icon, size: 30),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    path ?? 'No folder selected',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: path == null
                          ? Colors.grey
                          : Colors.blueGrey,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            OutlinedButton(
              onPressed: _loading ? null : onSelect,
              child: const Text('Select'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Icon(icon, size: 26),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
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
    if (attachments.isEmpty) return const SizedBox.shrink();

    return ExpansionTile(
      leading: Icon(icon),
      title: Text('$title (${attachments.length})'),
      children: attachments.map((attachment) {
        return ListTile(
          dense: true,
          title: Text(
            attachment.fileName,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            '${_formatSize(attachment.fileSize)}'
            '  •  SHA-256: '
            '${attachment.sha256 == null ? "Not verified" : "Verified"}',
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
        leading: Icon(
          Icons.menu_book,
          color: color,
        ),
        title: Text(
          book.bookId,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          '${book.totalFiles} files'
          ' • ${_formatSize(book.totalSizeBytes)}'
          ' • ${_statusText(book.status)}',
          style: TextStyle(color: color),
        ),
        children: [
          _attachmentList(
            'Covers',
            book.covers,
            Icons.image,
          ),
          _attachmentList(
            'Text files',
            book.texts,
            Icons.description,
          ),
          _attachmentList(
            'Audiobook chapters',
            book.audiobooks,
            Icons.headphones,
          ),
          if (book.hasDuplicates)
            const ListTile(
              leading: Icon(
                Icons.warning_amber,
                color: Colors.orange,
              ),
              title: Text('Duplicate content detected'),
              subtitle: Text(
                'Review duplicate files before proceeding.',
              ),
            ),
          if (book.issues.isNotEmpty)
            ...book.issues.map(
              (issue) => ListTile(
                leading: const Icon(
                  Icons.error_outline,
                  color: Colors.red,
                ),
                title: Text(issue.message),
                subtitle: Text(issue.filePath),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildResults() {
    final result = _result;
    if (result == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 25),
        const Text(
          'Scan Summary',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.4,
          children: [
            _statCard(
              'Books',
              '${result.totalBooks}',
              Icons.menu_book,
            ),
            _statCard(
              'Scanned',
              '${result.totalScanned}',
              Icons.folder_open,
            ),
            _statCard(
              'Verified',
              '${result.totalVerified}',
              Icons.verified,
            ),
            _statCard(
              'Ready',
              '${result.readyBooks}',
              Icons.check_circle,
            ),
            _statCard(
              'Warnings',
              '${result.warningBooks}',
              Icons.warning,
            ),
            _statCard(
              'Blocked',
              '${result.blockedBooks}',
              Icons.block,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.storage),
            title: const Text('Total verified file size'),
            trailing: Text(
              _formatSize(result.totalSizeBytes),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        if (result.duplicateGroups.isNotEmpty)
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.copy,
                color: Colors.orange,
              ),
              title: const Text('Duplicate groups'),
              trailing: Text(
                '${result.duplicateGroups.length}',
              ),
            ),
          ),
        if (result.globalIssues.isNotEmpty) ...[
          const SizedBox(height: 15),
          const Text(
            'Unmatched and Global Issues',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          ...result.globalIssues.map(
            (issue) => ListTile(
              leading: const Icon(
                Icons.error_outline,
                color: Colors.red,
              ),
              title: Text(issue.message),
              subtitle: Text(issue.filePath),
            ),
          ),
        ],
        const SizedBox(height: 18),
        const Text(
          'Books and Attachments',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        if (result.books.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text('No matching book attachments found.'),
            ),
          ),
        ...result.books.map(_bookCard),
        const SizedBox(height: 15),
        Card(
          child: ListTile(
            leading: Icon(
              result.canProceedToNextStage
                  ? Icons.check_circle
                  : Icons.info_outline,
              color: result.canProceedToNextStage
                  ? Colors.green
                  : Colors.orange,
            ),
            title: Text(
              result.canProceedToNextStage
                  ? 'Preview passed'
                  : 'Review required',
            ),
            subtitle: const Text(
              'This is a read-only preview. No files have been uploaded.',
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
                  const Text(
                    'Attachment Source Folders',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Select the three source folders. '
                    'Files are identified by BookID and filename, '
                    'not by their subfolder names.',
                  ),
                  const SizedBox(height: 12),
                  _folderSelector(
                    title: 'Cover files',
                    path: _coverDirectory,
                    icon: Icons.image,
                    onSelect: () => _selectFolder('cover'),
                  ),
                  _folderSelector(
                    title: 'Text files',
                    path: _textDirectory,
                    icon: Icons.description,
                    onSelect: () => _selectFolder('text'),
                  ),
                  _folderSelector(
                    title: 'Audiobook files',
                    path: _audioDirectory,
                    icon: Icons.headphones,
                    onSelect: () => _selectFolder('audio'),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _loading ? null : _runPreview,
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
                      color: Theme.of(context)
                          .colorScheme
                          .errorContainer,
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
