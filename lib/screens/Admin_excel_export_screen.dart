import 'package:flutter/material.dart';

import '../services/admin_bibliography_export_service.dart';

class AdminExcelExportScreen extends StatefulWidget {
  const AdminExcelExportScreen({super.key});

  @override
  State<AdminExcelExportScreen> createState() =>
      _AdminExcelExportScreenState();
}

class _AdminExcelExportScreenState
    extends State<AdminExcelExportScreen> {
  final TextEditingController _translatedTitleController =
      TextEditingController();
  final TextEditingController _persianTitleController =
      TextEditingController();
  final TextEditingController _subjectsController =
      TextEditingController();
  final TextEditingController _hashtagsController =
      TextEditingController();

  bool _loading = false;
  String? _message;
  String? _error;

  @override
  void dispose() {
    _translatedTitleController.dispose();
    _persianTitleController.dispose();
    _subjectsController.dispose();
    _hashtagsController.dispose();
    super.dispose();
  }

  Future<void> _exportExcel() async {
    if (_loading) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _message = null;
      _error = null;
    });

    try {
      final count =
          await AdminBibliographyExportService.exportAll(
        translatedTitle: _translatedTitleController.text,
        persianTitle: _persianTitleController.text,
        subjects: _subjectsController.text,
        hashtags: _hashtagsController.text,
      );

      if (!mounted) return;

      setState(() {
        _message = 'Excel export completed: $count records.';
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error
            .toString()
            .replaceFirst('Bad state: ', '');
        _loading = false;
      });
    }
  }

  void _clearFilters() {
    _translatedTitleController.clear();
    _persianTitleController.clear();
    _subjectsController.clear();
    _hashtagsController.clear();

    setState(() {
      _message = null;
      _error = null;
    });
  }

  Widget _buildFilterField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
  }) {
    return TextField(
      controller: controller,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      ),
    );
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.file_download_outlined,
                      size: 42,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Export bibliography',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Filter bibliography records and export them '
                      'using the official Aminbookhouse Excel template.',
                    ),
                    const SizedBox(height: 24),

                    _buildFilterField(
                      label: 'Translated Title',
                      hint: 'Search by translated title',
                      controller: _translatedTitleController,
                      icon: Icons.translate,
                    ),
                    const SizedBox(height: 16),

                    _buildFilterField(
                      label: 'Persian Title',
                      hint: 'Search by Persian title',
                      controller: _persianTitleController,
                      icon: Icons.title,
                    ),
                    const SizedBox(height: 16),

                    _buildFilterField(
                      label: 'Subjects',
                      hint: 'Search by subject',
                      controller: _subjectsController,
                      icon: Icons.category_outlined,
                    ),
                    const SizedBox(height: 16),

                    _buildFilterField(
                      label: 'Hashtags',
                      hint: 'Search by hashtag',
                      controller: _hashtagsController,
                      icon: Icons.tag,
                    ),
                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed:
                            _loading ? null : _exportExcel,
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
                          _loading
                              ? 'Exporting...'
                              : 'Export Excel',
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed:
                            _loading ? null : _clearFilters,
                        icon: const Icon(Icons.filter_alt_off),
                        label: const Text('Clear Filters'),
                      ),
                    ),

                    if (_message != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _message!,
                        style: TextStyle(
                          color: colors.primary,
                        ),
                      ),
                    ],

                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _error!,
                        style: TextStyle(
                          color: colors.error,
                        ),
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
