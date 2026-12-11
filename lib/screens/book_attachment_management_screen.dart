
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

  final _singleIdController = TextEditingController();
  final _multipleIdsController = TextEditingController();

  int _inputMode = 0; // 0 = single, 1 = multiple

  String? _coverDirectory;
  String? _textDirectory;
  String? _audioDirectory;

  BookAttachmentPreviewResult? _result;
  bool _loading = false;
  String? _error;
  List<String> _selectedBookIds = [];
  List<String> _duplicateInputIds = [];

  @override
  void dispose() {
    _singleIdController.dispose();
    _multipleIdsController.dispose();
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
    });
  }

  List<String> _readInputIds() {
    final source = _inputMode == 0
        ? _singleIdController.text
        : _multipleIdsController.text;

    final values = source
        .split(RegExp(r'[\s,;]+'))
        .map((value) => value.trim().toUpperCase())
        .where((value) => value.isNotEmpty)
        .toList();

    final unique = <String>[];
    final duplicates = <String>[];

    for (final id in values) {
      if (unique.contains(id)) {
        if (!duplicates.contains(id)) duplicates.add(id);
      } else {
        unique.add(id);
      }
    }

    _duplicateInputIds = duplicates;
    return unique;
  }

  Future<void> _runPreview() async {
    final requestedIds = _readInputIds();

    if (requestedIds.isEmpty) {
      setState(() {
        _error = _inputMode == 0
            ? 'Enter a BookID first.'
            : 'Enter at least one BookID. Use one ID per line.';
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
    });

    try {
      final books = await CatalogDatabase.instance.getBooks();

      final catalogIds = books
          .map((book) => book.catalogId?.trim().toUpperCase() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet();

      final unknownIds = requestedIds
          .where((id) => !catalogIds.contains(id))
          .toList();

      if (unknownIds.isNotEmpty) {
        throw Exception(
          'These BookIDs do not exist in the catalog:\n'
          '${unknownIds.join(', ')}\n\n'
          'Add the bibliographic records first, then scan their attachments.',
        );
      }

      final scanResult = await _scanner.scanAll(
        coverDirectory: _coverDirectory,
        textDirectory: _textDirectory,
        audiobookDirectory: _audioDirectory,
        bookIds: requestedIds.toSet(),
      );

      final integrityResult = await _integrity.verifyAll(
        attachments: scanResult.attachments,
      );

      final preview = _previewService.buildPreview(
        scanResult: scanResult,
        integrityResult: integrityResult,
        catalogBookIds: requestedIds,
        selectedBookIds: requestedIds,
      );

      if (!mounted) return;

      setState(() {
        _result = preview;
        _selectedBookIds = requestedIds;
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
                onPressed: _loading ? null : onClear,
                icon: const Icon(Icons.close),
              ),
            OutlinedButton(
              onPressed: _loading ? null : onSelect,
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
                  label: Text('Multiple Books'),
                  icon: Icon(Icons.library_books),
                ),
              ],
              selected: {_inputMode},
              onSelectionChanged: _loading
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
                enabled: !_loading,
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
              TextField(
                controller: _multipleIdsController,
                enabled: !_loading,
                minLines: 4,
                maxLines: 9,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'BookIDs',
                  hintText: 'UR0001\nAR0002\nBN0003',
                  helperText:
                      'Enter one BookID per line. Commas and semicolons are also accepted.',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.list_alt),
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) {
                  setState(() {
                    _result = null;
                    _error = null;
                  });
                },
              ),
            if (_duplicateInputIds.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Repeated IDs will be processed only once: '
                  '${_duplicateInputIds.join(', ')}',
                  style: const TextStyle(color: Colors.orange),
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
            _statCard('Selected books', '${_selectedBookIds.length}',
                Icons.menu_book),
            _statCard('Scanned files', '${result.totalScanned}',
                Icons.folder_open),
            _statCard('Verified files', '${result.totalVerified}',
                Icons.verified),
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
                  : 'Review required before upload',
            ),
            subtitle: const Text(
              'This stage only scans and verifies files. '
              'Nothing has been uploaded or changed.',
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
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Each folder is optional. Select only the categories '
                    'that have files. Files are matched by BookID in their '
                    'filenames, including files inside subfolders.',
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
                      onPressed: _loading ? null : _runPreview,
                      icon: _loading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.search),
                      label: Text(
                        _loading ? 'Scanning and verifying...' : 'Scan and Build Preview',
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
