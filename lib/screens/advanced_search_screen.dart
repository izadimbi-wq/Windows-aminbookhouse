
import 'package:flutter/material.dart';

import '../data/advanced_search_engine.dart';
import '../l10n/app_strings.dart';
import '../models/advanced_search_query.dart';
import '../models/book.dart';
import 'book_detail_screen.dart';

class AdvancedSearchScreen extends StatefulWidget {
  const AdvancedSearchScreen({super.key});

  @override
  State<AdvancedSearchScreen> createState() =>
      _AdvancedSearchScreenState();
}

class _SearchRow {
  SearchField field = SearchField.title;
  SearchOperator operator = SearchOperator.contains;
  final TextEditingController value = TextEditingController();
  final TextEditingController secondValue = TextEditingController();

  void dispose() {
    value.dispose();
    secondValue.dispose();
  }
}

class _AdvancedSearchScreenState extends State<AdvancedSearchScreen> {
  final List<_SearchRow> _rows = [_SearchRow()];

  BooleanOperator _booleanOperator = BooleanOperator.and;
  bool _negated = false;
  bool _hasText = false;
  bool _hasAudio = false;
  bool _advancedExpanded = false;

  Future<List<Book>>? _results;
  String? _error;

  String _t(String key) => AppStrings.get(context, key);

  static const Map<SearchField, String> _fields = {
    SearchField.title: 'title',
    SearchField.persianTitle: 'persian_title',
    SearchField.catalogId: 'book_id',
    SearchField.author: 'author',
    SearchField.translator: 'translator',
    SearchField.editor: 'editor',
    SearchField.publisher: 'publisher',
    SearchField.publicationPlace: 'publication_place',
    SearchField.publicationYear: 'publication_year',
    SearchField.language: 'language',
    SearchField.languageCode: 'language_code',
    SearchField.subjects: 'subjects',
    SearchField.keywords: 'keywords',
  };

  List<SearchOperator> _operators(SearchField field) {
    if (field == SearchField.publicationYear) {
      return [
        SearchOperator.equals,
        SearchOperator.greaterThan,
        SearchOperator.greaterThanOrEqual,
        SearchOperator.lessThan,
        SearchOperator.lessThanOrEqual,
        SearchOperator.between,
        SearchOperator.isEmpty,
        SearchOperator.isNotEmpty,
      ];
    }

    return [
      SearchOperator.contains,
      SearchOperator.equals,
      SearchOperator.startsWith,
      SearchOperator.endsWith,
      SearchOperator.doesNotContain,
      SearchOperator.isEmpty,
      SearchOperator.isNotEmpty,
    ];
  }

  String _operatorLabel(SearchOperator operator) {
    switch (operator) {
      case SearchOperator.contains:
        return _t('contains');
      case SearchOperator.equals:
        return _t('equals');
      case SearchOperator.startsWith:
        return _t('starts_with');
      case SearchOperator.endsWith:
        return _t('ends_with');
      case SearchOperator.doesNotContain:
        return _t('does_not_contain');
      case SearchOperator.isEmpty:
        return _t('is_empty');
      case SearchOperator.isNotEmpty:
        return _t('is_not_empty');
      case SearchOperator.greaterThan:
        return _t('greater_than');
      case SearchOperator.greaterThanOrEqual:
        return _t('at_least');
      case SearchOperator.lessThan:
        return _t('less_than');
      case SearchOperator.lessThanOrEqual:
        return _t('at_most');
      case SearchOperator.between:
        return _t('between');
    }
  }

  void _addRow() {
    setState(() {
      _rows.add(_SearchRow());
      _results = null;
      _error = null;
    });
  }

  void _removeRow(int index) {
    if (_rows.length == 1) return;

    setState(() {
      _rows.removeAt(index).dispose();
      _results = null;
      _error = null;
    });
  }

  void _clear() {
    for (final row in _rows) {
      row.dispose();
    }

    setState(() {
      _rows
        ..clear()
        ..add(_SearchRow());

      _booleanOperator = BooleanOperator.and;
      _negated = false;
      _hasText = false;
      _hasAudio = false;
      _results = null;
      _error = null;
    });
  }

  Future<void> _search() async {
    final expressions = <SearchExpression>[];

    for (final row in _rows) {
      final noValue =
          row.operator == SearchOperator.isEmpty ||
          row.operator == SearchOperator.isNotEmpty;

      final first = row.value.text.trim();
      final second = row.secondValue.text.trim();

      if (!noValue && first.isEmpty) {
        setState(() {
          _error = _t('complete_conditions');
          _results = null;
        });
        return;
      }

      if (row.operator == SearchOperator.between &&
          second.isEmpty) {
        setState(() {
          _error = _t('enter_both_years');
          _results = null;
        });
        return;
      }

      expressions.add(
        SearchCondition(
          field: row.field,
          operator: row.operator,
          value: first,
          secondValue: second.isEmpty ? null : second,
        ),
      );
    }

    if (_hasText) {
      expressions.add(
        const SearchCondition(
          field: SearchField.textAttachment,
          operator: SearchOperator.isNotEmpty,
        ),
      );
    }

    if (_hasAudio) {
      expressions.add(
        const SearchCondition(
          field: SearchField.audioAttachment,
          operator: SearchOperator.isNotEmpty,
        ),
      );
    }

    if (_negated) {
      final group = SearchGroup(
        expressions: expressions,
        operator: _booleanOperator,
      );

      expressions
        ..clear()
        ..add(
          SearchGroup(
            expressions: [group],
            negated: true,
          ),
        );
    }

    final query = AdvancedSearchQuery(
      root: SearchGroup(
        expressions: expressions,
        operator: _negated
            ? BooleanOperator.and
            : _booleanOperator,
      ),
    );

    setState(() {
      _error = null;
      _results = AdvancedSearchEngine.search(query);
    });
  }

  Widget _buildCondition(_SearchRow row, int index) {
    final operators = _operators(row.field);

    if (!operators.contains(row.operator)) {
      row.operator = operators.first;
    }

    final noValue =
        row.operator == SearchOperator.isEmpty ||
        row.operator == SearchOperator.isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${_t('condition')} ${index + 1}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  tooltip: _t('remove_condition'),
                  onPressed: _rows.length == 1
                      ? null
                      : () => _removeRow(index),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            DropdownButtonFormField<SearchField>(
              initialValue: row.field,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: _t('search_field'),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              items: _fields.entries.map((entry) {
                return DropdownMenuItem(
                  value: entry.key,
                  child: Text(_t(entry.value)),
                );
              }).toList(),
              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  row.field = value;
                  row.operator = _operators(value).first;
                  _results = null;
                });
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<SearchOperator>(
              initialValue: row.operator,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: _t('operator'),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              items: operators.map((operator) {
                return DropdownMenuItem(
                  value: operator,
                  child: Text(_operatorLabel(operator)),
                );
              }).toList(),
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  row.operator = value;
                  _results = null;
                });
              },
            ),
            if (!noValue) ...[
              const SizedBox(height: 10),
              TextField(
                controller: row.value,
                decoration: InputDecoration(
                  labelText: row.operator == SearchOperator.between
                      ? _t('first_value')
                      : _t('search_value'),
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              if (row.operator == SearchOperator.between) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: row.secondValue,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: _t('second_value'),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResults() {
    return FutureBuilder<List<Book>>(
      future: _results,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                '${_t('search_error')}: ${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final books = snapshot.data ?? const <Book>[];

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                '${books.length} ${_t(books.length == 1 ? 'result' : 'results')} ${_t('found')}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Expanded(
              child: books.isEmpty
                  ? Center(
                      child: Text(_t('no_matching_records')),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                      ),
                      itemCount: books.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: 5),
                      itemBuilder: (context, index) {
                        final book = books[index];

                        return Card(
                          child: ListTile(
                            leading: const Icon(
                              Icons.menu_book_outlined,
                            ),
                            title: Text(
                              book.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${book.language ?? _t('unknown')}'
                              ' · ${book.author ?? book.translator ?? ''}',
                              maxLines: 2,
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
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_t('advanced_search')),
      ),
      body: Column(
        children: [
          Expanded(
            flex: _results == null ? 1 : 5,
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                if (!_advancedExpanded) ...[
                  Text(
                    _t('build_combined_search'),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _rows.first.value,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _search(),
                    decoration: InputDecoration(
                      labelText: _t('search_value'),
                      hintText: _t('title'),
                      prefixIcon: const Icon(Icons.search),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
                Card(
                  margin: const EdgeInsets.only(top: 10),
                  child: ExpansionTile(
                    initiallyExpanded: _advancedExpanded,
                    onExpansionChanged: (expanded) {
                      setState(() => _advancedExpanded = expanded);
                    },
                    leading: const Icon(Icons.tune),
                    title: Text(_t('advanced_search')),
                    subtitle: Text(_t('build_combined_search')),
                    childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    children: [
                                  ...List.generate(
                  _rows.length,
                  (index) => _buildCondition(_rows[index], index),
                ),
                OutlinedButton.icon(
                  onPressed: _addRow,
                  icon: const Icon(Icons.add),
                  label: Text(_t('add_condition')),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<BooleanOperator>(
                  initialValue: _booleanOperator,
                  decoration: InputDecoration(
                    labelText: _t('combine_conditions'),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: BooleanOperator.and,
                      child: Text(_t('and_all')),
                    ),
                    DropdownMenuItem(
                      value: BooleanOperator.or,
                      child: Text(_t('or_any')),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _booleanOperator = value;
                      _results = null;
                    });
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_t('not_negate')),
                  value: _negated,
                  onChanged: (value) {
                    setState(() {
                      _negated = value;
                      _results = null;
                    });
                  },
                ),
                
ListTile(
  contentPadding: EdgeInsets.zero,
  dense: true,
  horizontalTitleGap: 4,
  minLeadingWidth: 32,
  leading: Transform.scale(
    scale: 0.88,
    child: Checkbox(
      value: _hasText,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize:
          MaterialTapTargetSize.shrinkWrap,
      onChanged: (value) {
        setState(() {
          _hasText = value ?? false;
          _results = null;
        });
      },
    ),
  ),
  title: Text(_t('text_attachment')),
),
ListTile(
  contentPadding: EdgeInsets.zero,
  dense: true,
  horizontalTitleGap: 4,
  minLeadingWidth: 32,
  leading: Transform.scale(
    scale: 0.88,
    child: Checkbox(
      value: _hasAudio,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize:
          MaterialTapTargetSize.shrinkWrap,
      onChanged: (value) {
        setState(() {
          _hasAudio = value ?? false;
          _results = null;
        });
      },
    ),
  ),
  title: Text(_t('audio_available')),
),


                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _search,
                        icon: const Icon(Icons.search),
                        label: Text(_t('search')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: _clear,
                      icon: const Icon(Icons.clear),
                      label: Text(_t('clear')),
                    ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_results != null)
            Expanded(
              flex: 4,
              child: _buildResults(),
            ),
        ],
      ),
    );
  }
}
