
import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import 'catalog_screen.dart';

class CreatorsScreen extends StatefulWidget {
  const CreatorsScreen({super.key});

  @override
  State<CreatorsScreen> createState() => _CreatorsScreenState();
}

class _CreatorsScreenState extends State<CreatorsScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  late Future<List<String>> _creatorsFuture;

  @override
  void initState() {
    super.initState();
    _creatorsFuture = _loadCreators();
  }

  Future<List<String>> _loadCreators() async {
    final books = await CatalogDatabase.instance.getBooks();

    final names = <String>{};

    for (final book in books) {
      for (final value in [
        book.author,
        book.translator,
        book.editor,
      ]) {
        if (value == null || value.trim().isEmpty) continue;

        // A single Excel cell can contain several contributors separated by '/'.
        for (final part in value.split('/')) {
          final name = part
              .replaceAll('\\u200c', ' ')
              .trim()
              .replaceAll(RegExp(r'\\s+'), ' ');
          if (name.isNotEmpty) names.add(name);
        }
      }
    }

    final result = names.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    return result;
  }

  List<String> _filter(List<String> creators) {
    final query = _searchController.text.trim().toLowerCase();

    if (query.isEmpty) return creators;

    return creators
        .where((name) => name.toLowerCase().contains(query))
        .toList();
  }

  void _openCreator(String name) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CatalogScreen(initialQuery: name),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Creators & Contributors'),
      ),
      body: SafeArea(
        child: FutureBuilder<List<String>>(
          future: _creatorsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState ==
                ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 42,
                    ),
                    const SizedBox(height: 12),
                    const Text('Could not load creators.'),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () {
                        setState(() {
                          _creatorsFuture = _loadCreators();
                        });
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }

            final allCreators = snapshot.data ?? const <String>[];
            final creators = _filter(allCreators);

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Search author, translator or editor...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.clear),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.people_alt_outlined,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${creators.length} creators',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: creators.isEmpty
                      ? const Center(
                          child: Text('No creators found.'),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            16, 8, 16, 20,
                          ),
                          itemCount: creators.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 6),
                          itemBuilder: (context, index) {
                            final name = creators[index];

                            return Card(
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor:
                                      colors.primaryContainer,
                                  child: Icon(
                                    Icons.person_outline,
                                    color: colors.onPrimaryContainer,
                                  ),
                                ),
                                title: Text(
                                  name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: const Icon(
                                  Icons.chevron_right,
                                ),
                                onTap: () => _openCreator(name),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
