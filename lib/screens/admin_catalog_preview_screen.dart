import 'dart:io';

import 'package:excel_community/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../models/catalog_preview_report.dart';
import '../services/catalog_preview_service.dart';

class AdminCatalogPreviewScreen extends StatefulWidget {
  const AdminCatalogPreviewScreen({super.key});

  @override
  State<AdminCatalogPreviewScreen> createState() =>
      _AdminCatalogPreviewScreenState();
}

class _AdminCatalogPreviewScreenState
    extends State<AdminCatalogPreviewScreen> {
  File? _excelFile;
  Directory? _attachmentRoot;
  CatalogPreviewReport? _report;

  bool _loading = false;
  String? _error;

  Future<void> _selectExcelFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
        withData: false,
      );

      if (result == null || result.files.isEmpty) return;

      final path = result.files.single.path;
      if (path == null || path.isEmpty) {
        _showMessage('مسیر فایل انتخاب‌شده قابل دسترسی نیست.');
        return;
      }

      if (!path.toLowerCase().endsWith('.xlsx')) {
        _showMessage('لطفاً یک فایل با پسوند XLSX انتخاب کنید.');
        return;
      }

      setState(() {
        _excelFile = File(path);
        _report = null;
        _error = null;
      });
    } catch (e) {
      _showMessage('خطا در انتخاب فایل Excel: $e');
    }
  }

  Future<void> _selectAttachmentFolder() async {
    try {
      final path = await FilePicker.platform.getDirectoryPath();

      if (path == null || path.isEmpty) return;

      setState(() {
        _attachmentRoot = Directory(path);
        _report = null;
        _error = null;
      });
    } catch (e) {
      _showMessage('خطا در انتخاب پوشه پیوست‌ها: $e');
    }
  }

  Future<void> _runPreview() async {
    if (_excelFile == null) {
      _showMessage('ابتدا فایل Excel را انتخاب کنید.');
      return;
    }

    if (_attachmentRoot == null) {
      _showMessage('ابتدا پوشه اصلی پیوست‌ها را انتخاب کنید.');
      return;
    }

    if (!await _excelFile!.exists()) {
      _showMessage('فایل Excel در مسیر انتخاب‌شده پیدا نشد.');
      return;
    }

    if (!await _attachmentRoot!.exists()) {
      _showMessage('پوشه پیوست‌ها در مسیر انتخاب‌شده پیدا نشد.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _report = null;
    });

    try {
      final report = await CatalogPreviewService.preview(
        excelFile: _excelFile!,
        attachmentRoot: _attachmentRoot!,
      );

      if (!mounted) return;

      setState(() {
        _report = report;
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

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget _selectionCard({
    required String title,
    required String description,
    required String buttonText,
    required IconData icon,
    required VoidCallback onPressed,
    String? selectedPath,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(description),
            if (selectedPath != null) ...[
              const SizedBox(height: 10),
              SelectableText(
                selectedPath,
                textDirection: TextDirection.ltr,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _loading ? null : onPressed,
              icon: const Icon(Icons.folder_open),
              label: Text(buttonText),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCard(String title, int value, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icon, size: 25),
            const SizedBox(height: 8),
            Text(
              value.toString(),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              title,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatistics(CatalogPreviewReport report) {
    final items = <Widget>[
      _statCard('کل رکوردها', report.totalRecords, Icons.menu_book),
      _statCard('شناسه معتبر', report.validCount, Icons.check_circle_outline),
      _statCard('شناسه نامعتبر', report.invalidCount, Icons.error_outline),
      _statCard('شناسه تکراری', report.duplicateCount, Icons.content_copy),
      _statCard('زبان جدید', report.newLanguageCount, Icons.language),
      _statCard('مجموع پیوست‌ها', report.totalAttachments, Icons.attach_file),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.55,
      children: items,
    );
  }

  Widget _buildStringList(
    String title,
    List<String> values,
  ) {
    if (values.isEmpty) return const SizedBox.shrink();

    return Card(
      child: ExpansionTile(
        title: Text('$title (${values.length})'),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: values
                  .map(
                    (value) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: SelectableText(
                        value,
                        textDirection: TextDirection.ltr,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrefixes(CatalogPreviewReport report) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'پیشوندهای شناسایی‌شده زبان‌ها',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: report.detectedPrefixes
                  .map((prefix) => Chip(label: Text(prefix)))
                  .toList(),
            ),
            if (report.newPrefixes.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'پیشوندهای جدید',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: report.newPrefixes
                    .map(
                      (prefix) => Chip(
                        label: Text(prefix),
                        backgroundColor: Colors.orange.withValues(alpha: 0.15),
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAttachmentCounts(CatalogPreviewReport report) {
    if (report.attachmentCounts.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: ExpansionTile(
        title: const Text('تعداد پیوست‌ها برای هر کتاب'),
        children: report.attachmentCounts.entries.map((entry) {
          return ListTile(
            dense: true,
            title: Text(
              entry.key,
              textDirection: TextDirection.ltr,
            ),
            trailing: Text('${entry.value} فایل'),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMessages(
    String title,
    List<String> messages, {
    required IconData icon,
  }) {
    if (messages.isEmpty) return const SizedBox.shrink();

    return Card(
      child: ExpansionTile(
        leading: Icon(icon),
        title: Text('$title (${messages.length})'),
        children: messages.map((message) {
          return ListTile(
            dense: true,
            leading: const Icon(Icons.info_outline, size: 18),
            title: Text(message),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildReport() {
    final report = _report;
    if (report == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Text(
          'گزارش پیش‌نمایش',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        _buildStatistics(report),
        _buildPrefixes(report),
        _buildAttachmentCounts(report),
        _buildStringList(
          'شناسه‌های نامعتبر',
          report.invalidBookIds,
        ),
        _buildStringList(
          'شناسه‌های تکراری',
          report.duplicateBookIds,
        ),
        _buildStringList(
          'پوشه‌های پیوست پیدا نشده',
          report.missingAttachmentFolders,
        ),
        _buildMessages(
          'هشدارها',
          report.warnings,
          icon: Icons.warning_amber,
        ),
        _buildMessages(
          'خطاها',
          report.errors,
          icon: Icons.error_outline,
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: Icon(
              report.canProceed ? Icons.check_circle : Icons.info_outline,
              color: report.canProceed ? Colors.green : null,
            ),
            title: Text(
              report.canProceed
                  ? 'پیش‌نمایش بدون خطای مسدودکننده'
                  : 'پیش‌نمایش دارای موارد نیازمند بررسی',
            ),
            subtitle: const Text(
              'این گزارش به‌تنهایی هیچ داده‌ای را ثبت یا تغییر نمی‌دهد.',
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
        title: const Text('کارگاه پیش‌نمایش ورود کتاب و پیوست‌ها'),
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: Theme.of(context).colorScheme.secondaryContainer,
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.visibility_outlined),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'فقط پیش‌نمایش؛ هیچ تغییری ذخیره نمی‌شود. '
                        'در این مرحله اطلاعات پایگاه داده، فایل‌ها و '
                        'پوشه‌های پیوست دست‌نخورده باقی می‌مانند.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            _selectionCard(
              title: 'فایل Excel کتاب‌شناسی',
              description: 'فایل XLSX دارای شیت Bibliography را انتخاب کنید.',
              buttonText: 'انتخاب فایل Excel',
              icon: Icons.table_chart,
              onPressed: _selectExcelFile,
              selectedPath: _excelFile?.path,
            ),
            _selectionCard(
              title: 'پوشه اصلی پیوست‌ها',
              description:
                  'پوشه BookAttachments را انتخاب کنید؛ '
                  'پوشه‌ها فقط خوانده و بررسی می‌شوند.',
              buttonText: 'انتخاب پوشه پیوست‌ها',
              icon: Icons.folder,
              onPressed: _selectAttachmentFolder,
              selectedPath: _attachmentRoot?.path,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loading ? null : _runPreview,
              icon: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.fact_check_outlined),
              label: Text(
                _loading ? 'در حال بررسی...' : 'اجرای پیش‌نمایش',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SelectableText(_error!),
                ),
              ),
            ],
            _buildReport(),
          ],
        ),
      ),
    );
  }
}
