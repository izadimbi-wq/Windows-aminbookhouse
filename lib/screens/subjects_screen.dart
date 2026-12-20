
import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import '../models/book.dart';
import '../services/subject_index.dart';
import '../l10n/bibliographic_labels.dart';
import '../l10n/subject_localization.dart';
import 'book_detail_screen.dart';

class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen> {
  // Build the subject index once per screen visit, not on every rebuild.
  late final Future<SubjectIndex> _subjectIndexFuture =
      CatalogDatabase.instance.getBooks().then(classifyBooks);

  final TextEditingController _searchController =
      TextEditingController();

  SubjectDefinition? _selected;
  String _search = '';

  String _categoryTitle(String categoryId, String fallback) {
    return localizedSubjectCategory(
      context,
      categoryId,
      fallback,
    );
  }

  String _ui(String key) {
    return subjectUi(context, key);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Book> _filteredBooks(List<Book> books) {
    final query = _search.trim().toLowerCase();

    if (query.isEmpty) return books;

    return books.where((book) {
      final searchable = [
        book.title,
        book.persianTitle ?? '',
        book.originalTitle ?? '',
        book.author ?? '',
        book.translator ?? '',
        book.editor ?? '',
        book.subjects ?? '',
        book.hashtags ?? '',
        book.catalogId ?? '',
      ].join(' ').toLowerCase();

      return searchable.contains(query);
    }).toList(growable: false);
  }

  void _selectSubject(SubjectDefinition subject) {
    setState(() {
      _selected = subject;
      _search = '';
      _searchController.clear();
    });
  }

  void _clearSelection() {
    setState(() {
      _selected = null;
      _search = '';
      _searchController.clear();
    });
  }

  Map<SubjectDefinition, List<Book>> _selectedSubjectBooks(
    SubjectIndex index,
  ) {
    if (_selected == null) {
      return const {};
    }

    return index.subjectsByCategory[_selected!.categoryId] ??
        const {};
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_ui('page_title')),
        actions: [
          if (_selected != null)
            IconButton(
              tooltip: _ui('all_categories'),
              onPressed: _clearSelection,
              icon: const Icon(Icons.grid_view_rounded),
            ),
        ],
      ),
      body: FutureBuilder<SubjectIndex>(
        future: _subjectIndexFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _ui('load_error'),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final index = snapshot.data ??
              const SubjectIndex(
                categories: [],
                subjectsByCategory: {},
              );

          if (_selected == null) {
            return _buildCategoryList(index);
          }

          return _buildSubjectBooks(
            index,
            _selectedSubjectBooks(index),
          );
        },
      ),
    );
  }

  Widget _buildCategoryList(SubjectIndex index) {
    final hasVisibleCategory = index.categories.any((category) {
      if (category.parentId != null) return false;
      return index.subjectsByCategory.containsKey(category.id) ||
          category.id.startsWith('custom:') ||
          index.categories.any((child) => child.parentId == category.id);
    });

    if (!hasVisibleCategory) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _ui('no_subjects'),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(_ui('intro')),
        const SizedBox(height: 16),

        ...index.categories
            .where((category) {
              if (category.parentId != null) return false;
              final hasOwnSubjects =
                  index.subjectsByCategory.containsKey(category.id);
              final hasChildren = index.categories.any(
                (child) => child.parentId == category.id,
              );
              return hasOwnSubjects || hasChildren;
            })
            .map((category) {
          final subjects =
              index.subjectsByCategory[category.id] ?? const {};

          final childCategories = index.categories
              .where(
                (child) => child.parentId == category.id,
              )
              .toList(growable: false);

          final bookIds = <String>{};

          for (final books in subjects.values) {
            for (final book in books) {
              bookIds.add(book.id);
            }
          }

          return Card(
            clipBehavior: Clip.antiAlias,
            margin: const EdgeInsets.only(bottom: 12),
            child: ExpansionTile(
              leading: const CircleAvatar(
                child: Icon(Icons.folder_outlined),
              ),
              title: Text(
                _categoryTitle(category.id, category.title),
                textAlign: TextAlign.start,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                '${subjects.length + childCategories.length} ${_ui('subjects_count')} · '
                '${bookIds.length} ${_ui('editions_count')}',
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    12,
                    0,
                    12,
                    12,
                  ),
                  child: Column(
                    children: subjects.entries.map((entry) {
                      final subject = entry.key;
                      final subjectBooks = entry.value;

                      return ListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(
                          horizontal: 8,
                        ),
                        leading: const Icon(
                          Icons.tag,
                          color: Colors.brown,
                        ),
                        title: Directionality(
                          textDirection: TextDirection.rtl,
                          child: Text(
                            subject.title,
                            textAlign: TextAlign.right,
                          ),
                        ),
                        subtitle: Directionality(
                          textDirection: TextDirection.rtl,
                          child: Text(
                            subject.tags.join('  '),
                            textAlign: TextAlign.right,
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('${subjectBooks.length}'),
                            const SizedBox(width: 8),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                        onTap: () {
                          _selectSubject(subject);
                        },
                      );
                    }).toList(),
                  ),
                ),
                ...childCategories.map(
                  (child) => _buildNestedCategoryTile(child, index),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }


  Widget _buildNestedCategoryTile(
    SubjectCategory category,
    SubjectIndex index,
  ) {
    final subjects =
        index.subjectsByCategory[category.id] ?? const {};

    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 20),
      child: ExpansionTile(
        leading: const Icon(Icons.subdirectory_arrow_right),
        title: Directionality(
          textDirection: TextDirection.rtl,
          child: Text(
            category.title,
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        subtitle: Text(
          '${subjects.length} ${_ui('subjects_count')}',
        ),
        children: [
          ...subjects.entries.map((entry) {
            final subject = entry.key;
            final subjectBooks = entry.value;
            return ListTile(
              contentPadding: const EdgeInsetsDirectional.only(
                start: 24,
                end: 12,
              ),
              leading: const Icon(Icons.tag, color: Colors.brown),
              title: Directionality(
                textDirection: TextDirection.rtl,
                child: Text(subject.title, textAlign: TextAlign.right),
              ),
              subtitle: Directionality(
                textDirection: TextDirection.rtl,
                child: Text(
                  subject.tags.join('  '),
                  textAlign: TextAlign.right,
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${subjectBooks.length}'),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right),
                ],
              ),
              onTap: () => _selectSubject(subject),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSubjectBooks(
    SubjectIndex index,
    Map<SubjectDefinition, List<Book>> categorySubjects,
  ) {
    final selectedBooks =
        categorySubjects[_selected] ?? const <Book>[];

    final filteredBooks = _filteredBooks(selectedBooks);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          _categoryTitle(
            _selected!.categoryId,
            _selected!.categoryTitle,
          ),
          textAlign: TextAlign.start,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),

        Directionality(
          textDirection: TextDirection.rtl,
          child: Text(
            _selected!.title,
            textAlign: TextAlign.right,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),

        const SizedBox(height: 12),

        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _selected!.tags.map((tag) {
            return Chip(
              avatar: const Icon(
                Icons.tag,
                size: 16,
              ),
              label: Directionality(
                textDirection: TextDirection.rtl,
                child: Text(tag),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 12),

        TextField(
          controller: _searchController,
          onChanged: (value) {
            setState(() => _search = value);
          },
          decoration: InputDecoration(
            hintText: _ui('search_books'),
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _search.isEmpty
                ? null
                : IconButton(
                    onPressed: () {
                      setState(() {
                        _searchController.clear();
                        _search = '';
                      });
                    },
                    icon: const Icon(Icons.clear),
                  ),
            border: const OutlineInputBorder(),
          ),
        ),

        const SizedBox(height: 12),

        Text(
          '${filteredBooks.length} ${_ui('related_editions')}',
        ),

        const SizedBox(height: 8),

        if (filteredBooks.isEmpty)
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              _ui('no_books'),
              textAlign: TextAlign.center,
            ),
          ),

        ...filteredBooks.map((book) {
          final direction =
              bookTextDirection(book.languageCode);

          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const Icon(
                Icons.menu_book_outlined,
              ),
              title: Directionality(
                textDirection: direction,
                child: Text(
                  book.title,
                  textAlign:
                      direction == TextDirection.rtl
                          ? TextAlign.right
                          : TextAlign.left,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Directionality(
                    textDirection: direction,
                    child: Text(
                      book.language ?? _ui('unknown_language'),
                      textAlign:
                          direction == TextDirection.rtl
                              ? TextAlign.right
                              : TextAlign.left,
                    ),
                  ),

                  if (book.catalogId != null &&
                      book.catalogId!.isNotEmpty)
                    Text(
                      '${_ui('book_id')}: ${book.catalogId}',
                      textDirection: TextDirection.ltr,
                    ),

                  if (book.persianTitle != null &&
                      book.persianTitle!.isNotEmpty)
                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: Text(
                        'عنوان فارسی: ${book.persianTitle}',
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
              trailing: const Icon(
                Icons.chevron_right,
              ),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        BookDetailScreen(book: book),
                  ),
                );
              },
            ),
          );
        }),
      ],
    );
  }
}
