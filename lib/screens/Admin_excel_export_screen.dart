
import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import '../services/catalog_export_service.dart';

class AdminExcelExportScreen extends StatefulWidget {
  const AdminExcelExportScreen({super.key});

  @override
  State<AdminExcelExportScreen> createState() =>
      _AdminExcelExportScreenState();
}

class _AdminExcelExportScreenState
    extends State<AdminExcelExportScreen> {
  bool _loading = false;
  String? _message;
  String? _error;

  Future<void> _exportExcel() async {
    if (_loading) return;

    setState(() {
      _loading = true;
      _message = null;
      _error = null;
    });

    try {
      final books = await CatalogDatabase.instance.getBooks();

      if (books.isEmpty) {
        throw StateError('There are no book records to export.');
      }

      await CatalogExportService.saveExcel(books);

      if (!mounted) return;

      setState(() {
        _message = 'Excel export completed: ${books.length} records.';
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString().replaceFirst('Bad state: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Export Excel'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.file_download_outlined, size: 42),
                    const SizedBox(height: 16),
                    Text(
                      'Export complete bibliography',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Create an Excel workbook containing all records '
                      'currently stored in the Windows catalog.',
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _loading ? null : _exportExcel,
                        icon: _loading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.file_download),
                        label: Text(
                          _loading ? 'Exporting...' : 'Export all records',
                        ),
                      ),
                    ),
                    if (_message != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _message!,
                        style: TextStyle(color: colors.primary),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _error!,
                        style: TextStyle(color: colors.error),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
