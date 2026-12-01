import 'package:flutter/material.dart';
import '../data/catalog_database.dart';
import '../models/book.dart';
import 'book_detail_screen.dart';

class AdvancedSearchScreen extends StatefulWidget {
  const AdvancedSearchScreen({super.key});
  @override
  State<AdvancedSearchScreen> createState() => _AdvancedSearchScreenState();
}

class _AdvancedSearchScreenState extends State<AdvancedSearchScreen> {
  final _title = TextEditingController();
  final _authors = TextEditingController();
  final _publisher = TextEditingController();
  final _place = TextEditingController();
  final _years = TextEditingController();
  final _subjects = TextEditingController();
  Future<List<Book>>? _results;

  void _search() => setState(() => _results = CatalogDatabase.instance.advancedSearch(
    title: _title.text, authors: _authors.text, publisher: _publisher.text,
    publicationPlace: _place.text, years: _years.text, subjects: _subjects.text));

  void _clear() {
    for (final c in [_title, _authors, _publisher, _place, _years, _subjects]) { c.clear(); }
    setState(() => _results = null);
  }

  @override
  void dispose() { for (final c in [_title, _authors, _publisher, _place, _years, _subjects]) { c.dispose(); } super.dispose(); }

  Widget _field(String label, TextEditingController controller, {String? hint}) => Padding(padding: const EdgeInsets.only(bottom: 10), child: TextField(controller: controller, textInputAction: TextInputAction.next, decoration: InputDecoration(labelText: label, hintText: hint, border: const OutlineInputBorder(), isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13))));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Advanced Search')),
    body: Column(children: [
      Expanded(child: ListView(padding: const EdgeInsets.all(14), children: [
        Text('Search bibliographic records. Filled fields are combined.', style: Theme.of(context).textTheme.bodyMedium), const SizedBox(height: 14),
        _field('Title', _title), _field('Authors', _authors, hint: 'Author, translator or editor'),
        _field('Publisher', _publisher), _field('Place publisher', _place),
        _field('Years', _years, hint: 'e.g. 2015 or 2010-2020'), _field('Subjects', _subjects),
        Row(children: [Expanded(child: FilledButton.icon(onPressed: _search, icon: const Icon(Icons.search), label: const Text('Search'))), const SizedBox(width: 10), OutlinedButton.icon(onPressed: _clear, icon: const Icon(Icons.clear), label: const Text('Clear'))]),
        if (_results != null) FutureBuilder<List<Book>>(future: _results, builder: (context, s) { if (s.connectionState == ConnectionState.waiting) return const LinearProgressIndicator(); if (s.hasError) return const Text('Search could not be completed. Please try again.'); final n = s.data?.length ?? 0; return Text('$n ${n == 1 ? 'result' : 'results'} found'); }),
      ])),
      if (_results != null) SizedBox(height: MediaQuery.sizeOf(context).height * .34, child: FutureBuilder<List<Book>>(future: _results, builder: (context, s) {
        if (s.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (s.hasError) return const Center(child: Text('Unable to load search results.'));
        final books = s.data ?? const <Book>[]; if (books.isEmpty) return const Center(child: Text('No matching records found.'));
        return ListView.separated(padding: const EdgeInsets.fromLTRB(14, 0, 14, 16), itemCount: books.length, separatorBuilder: (_, __) => const SizedBox(height: 5), itemBuilder: (context, i) { final b = books[i]; return Card(child: ListTile(dense: true, leading: const Icon(Icons.menu_book_outlined), title: Text(b.title, maxLines: 2, overflow: TextOverflow.ellipsis), subtitle: Text('${b.language ?? 'Unknown language'} · ${b.translator ?? 'No translator listed'}'), onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => BookDetailScreen(book: b))))); });
      })),
    ]),
  );
}
