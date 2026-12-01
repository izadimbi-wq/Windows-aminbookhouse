import 'package:flutter/material.dart';

import '../models/book.dart';
import '../services/catalog_export_service.dart';

class CatalogExportActions extends StatelessWidget {
  const CatalogExportActions({required this.results, super.key});
  final Future<List<Book>> results;

  Future<void> _run(BuildContext context, String action) async {
    try {
      final books = await results;
      if (books.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('There are no results to export.')),
          );
        }
        return;
      }
      switch (action) {
        case 'excel': await CatalogExportService.saveExcel(books); break;
        case 'pdf': await CatalogExportService.savePdf(books); break;
        case 'print': await CatalogExportService.printResults(books); break;
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    tooltip: 'Export or print current results',
    icon: const Icon(Icons.file_download_outlined),
    onSelected: (value) => _run(context, value),
    itemBuilder: (_) => const [
      PopupMenuItem(value: 'excel', child: ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.table_chart_outlined), title: Text('Save results to Excel'))),
      PopupMenuItem(value: 'pdf', child: ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.picture_as_pdf_outlined), title: Text('Save results to PDF'))),
      PopupMenuItem(value: 'print', child: ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.print_outlined), title: Text('Print'))),
    ],
  );
}
