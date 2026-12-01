import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import '../models/book.dart';
import '../l10n/bibliographic_labels.dart';
import '../widgets/catalog_export_actions.dart';
import 'advanced_search_screen.dart';
import 'book_detail_screen.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({
    this.initialQuery = '',
    this.initialLanguageCode,
    this.initialPublicationPlace,
    super.key,
  });

  final String initialQuery;
  final String? initialLanguageCode;
  final String? initialPublicationPlace;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final TextEditingController _searchController = TextEditingController();

  String? _languageCode;
  late Future<List<Book>> _booksFuture;
  late Future<List<Map<String, String>>> _languagesFuture;

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.initialQuery;
    _languageCode = widget.initialLanguageCode;
    _booksFuture = _loadBooks();
    _languagesFuture = CatalogDatabase.instance.getLanguages();
  }

  Future<List<Book>> _loadBooks() {
    return CatalogDatabase.instance.getBooks(
      query: _searchController.text,
      languageCode: _languageCode,
      publicationPlace: widget.initialPublicationPlace,
    );
  }

  void _refresh() {
    setState(() {
      _booksFuture = _loadBooks();
    });
  }

  void _clearSearch() {
    _searchController.clear();
    _refresh();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openBook(Book book) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookDetailScreen(book: book),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Book catalog'),
        actions: [
          CatalogExportActions(results: _booksFuture),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => _refresh(),
              decoration: InputDecoration(
                hintText:
                    'Search titles, Book ID, subjects, people, publishers...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Clear search',
                  onPressed: _clearSearch,
                  icon: const Icon(Icons.clear),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
            child: FutureBuilder<List<Book>>(
              future: _booksFuture,
              builder: (context, snapshot) {
                final count = snapshot.data?.length;
                final label =
                    snapshot.connectionState == ConnectionState.waiting
                        ? 'Counting results…'
                        : count == null
                            ? 'Results unavailable'
                            : '$count ${count == 1 ? 'result' : 'results'} found';

                return Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: FutureBuilder<List<Map<String, String>>>(
              future: _languagesFuture,
              builder: (context, snapshot) {
                final languages = snapshot.data ?? const [];

                return DropdownButtonFormField<String?>(
                  value: _languageCode,
                  decoration: const InputDecoration(
                    labelText: 'Filter by language',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('All languages'),
                    ),
                    ...languages.map(
                      (language) => DropdownMenuItem<String?>(
                        value: language['code'],
                        child: Text(
                          '${language['name']} (${language['count']})',
                        ),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _languageCode = value;
                      _booksFuture = _loadBooks();
                    });
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AdvancedSearchScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.manage_search),
                label: const Text('Advanced Search'),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Book>>(
              future: _booksFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return _CatalogLoadError(
                    error: snapshot.error,
                    onRetry: _refresh,
                  );
                }

                final books = snapshot.data ?? const <Book>[];
                if (books.isEmpty) {
                  return const Center(
                    child: Text('No matching books found.'),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  itemCount: books.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final book = books[index];
                    return _CatalogBookCard(
                      book: book,
                      onTap: () => _openBook(book),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CatalogLoadError extends StatelessWidget {
  const _CatalogLoadError({
    required this.error,
    required this.onRetry,
  });

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final details = error?.toString() ?? 'Unknown error';

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 42,
              color: Colors.red,
            ),
            const SizedBox(height: 12),
            Text(
              'The catalog could not be loaded.',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            SelectableText(
              details,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CatalogBookCard extends StatelessWidget {
  const _CatalogBookCard({
    required this.book,
    required this.onTap,
  });

  final Book book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final catalogId = book.catalogId?.trim().isNotEmpty == true
        ? book.catalogId!.trim()
        : 'Not assigned';

    final persianTitle = book.persianTitle?.trim();
    final summary = book.summaryText?.trim();

    final hasPersianTitle =
        persianTitle != null && persianTitle.isNotEmpty;
    final hasSummary = summary != null && summary.isNotEmpty;
    final hasPdf = book.pdfSource != null;
    final hasAudiobook =
        book.audiobookAssetPath?.trim().isNotEmpty == true;

    return Directionality(
      textDirection: bookTextDirection(book.languageCode),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          fontFamily: bookFontFamily(book.languageCode),
        ),
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Padding(
                          padding:
                              const EdgeInsetsDirectional.only(end: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                book.title,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (hasPersianTitle) ...[
                                const SizedBox(height: 6),
                                Text(
                                  persianTitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textDirection: TextDirection.rtl,
                                  textAlign: TextAlign.right,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontFamily: persianFieldFontFamily(),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 9),
                              if (book.author?.trim().isNotEmpty == true)
                                _BookMetaLine(
                                  label: 'Author',
                                  value: book.author!,
                                ),
                              if (book.translator?.trim().isNotEmpty == true)
                                _BookMetaLine(
                                  label: 'Translator',
                                  value: book.translator!,
                                ),
                              if (book.editor?.trim().isNotEmpty == true)
                                _BookMetaLine(
                                  label: 'Editor',
                                  value: book.editor!,
                                ),
                              if (book.language?.trim().isNotEmpty == true)
                                _BookMetaLine(
                                  label: 'Language',
                                  value: book.language!,
                                ),
                              if (book.publicationPlace?.trim().isNotEmpty == true)
                                _BookMetaLine(
                                  label: 'Publication Place',
                                  value: book.publicationPlace!,
                                ),
                              if (book.publisher?.trim().isNotEmpty == true)
                                _BookMetaLine(
                                  label: 'Publisher',
                                  value: book.publisher!,
                                ),
                              if (book.publicationYear != null)
                                _BookMetaLine(
                                  label: 'Year',
                                  value: '${book.publicationYear}',
                                ),
                            ],
                          ),
                        ),
                      ),
                      _BookCover(path: book.coverImagePath),
                    ],
                  ),
                  if (book.subjects?.trim().isNotEmpty == true) ...[
                    const SizedBox(height: 10),
                    Divider(height: 1, color: theme.dividerColor),
                    const SizedBox(height: 8),
                    Text(
                      'Subjects',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      book.subjects!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        height: 1.4,
                      ),
                    ),
                  ],
                  if (hasSummary) ...[
                    const SizedBox(height: 12),
                    Divider(height: 1, color: theme.dividerColor),
                    const SizedBox(height: 9),
                    Text(
                      'Summary & Description',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      summary,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        height: 1.45,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Divider(height: 1, color: theme.dividerColor),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (hasPdf) ...[
                        Icon(
                          Icons.picture_as_pdf_outlined,
                          size: 17,
                          color: theme.colorScheme.secondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'PDF',
                          style: theme.textTheme.labelSmall,
                        ),
                        const SizedBox(width: 14),
                      ],
                      if (hasAudiobook) ...[
                        Icon(
                          Icons.headphones_outlined,
                          size: 17,
                          color: theme.colorScheme.secondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Audio Book',
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                      const Spacer(),
                      Flexible(
                        child: Text(
                          'Book ID: $catalogId',
                          textAlign: TextAlign.end,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BookMetaLine extends StatelessWidget {
  const _BookMetaLine({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Text(
        '$label: $value',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}

class _BookCover extends StatelessWidget {
  const _BookCover({
    required this.path,
  });

  final String? path;

  static const double _width = 88;
  static const double _height = 128;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(7),
      child: SizedBox(
        width: _width,
        height: _height,
        child: path != null && path!.isNotEmpty
            ? Image.asset(
                path!,
                width: _width,
                height: _height,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => _placeholder(),
              )
            : _placeholder(),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: const Color(0xFFE9E4D8),
      alignment: Alignment.center,
      child: const Icon(
        Icons.menu_book_rounded,
        color: Color(0xFF17324D),
        size: 34,
      ),
    );
  }
}
