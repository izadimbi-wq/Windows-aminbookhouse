import 'package:flutter/material.dart';

import '../services/admin_bibliography_export_service.dart';
import '../services/android_catalog_excel_backup_service.dart';
import '../services/catalog_windows_sync_export_service.dart';

class AdminExcelExportScreen extends StatefulWidget {
  const AdminExcelExportScreen({super.key});

  @override
  State<AdminExcelExportScreen> createState() => _AdminExcelExportScreenState();
}

class _AdminExcelExportScreenState extends State<AdminExcelExportScreen> {
  final _translatedTitleController = TextEditingController();
  final _persianTitleController = TextEditingController();
  final _subjectsController = TextEditingController();
  final _hashtagsController = TextEditingController();
  final _bookIdController = TextEditingController();
  final _languageController = TextEditingController();
  final _authorController = TextEditingController();
  final _publisherController = TextEditingController();

  bool _loading = false;
  String? _message;
  String? _error;

  @override
  void dispose() {
    for (final controller in [
      _translatedTitleController,
      _persianTitleController,
      _subjectsController,
      _hashtagsController,
      _bookIdController,
      _languageController,
      _authorController,
      _publisherController,
    ]) {
      controller.dispose();
    }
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
      final count = await AdminBibliographyExportService.exportAll(
        translatedTitle: _translatedTitleController.text,
        persianTitle: _persianTitleController.text,
        subjects: _subjectsController.text,
        hashtags: _hashtagsController.text,
        bookId: _bookIdController.text,
        language: _languageController.text,
        author: _authorController.text,
        publisher: _publisherController.text,
      );
      if (!mounted) return;
      setState(() {
        _message = 'فایل اکسل با موفقیت ساخته شد؛ تعداد رکوردها: $count';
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

  Future<void> _backupAndroidExcel() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    setState(() { _loading = true; _message = null; _error = null; });
    try {
      final result = await AndroidCatalogExcelBackupService.exportFromGitHub();
      if (!mounted) return;
      final date = result.generatedAt.isEmpty ? '' : '؛ زمان snapshot: ${result.generatedAt}';
      setState(() {
        _message = 'فایل پشتیبان اکسل از مخزن اندروید با ${result.recordCount} رکورد ساخته شد$date. پایگاه داده ویندوز تغییر نکرد.';
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() { _error = error.toString().replaceFirst('Bad state: ', ''); _loading = false; });
    }
  }

  Future<void> _exportSyncJson() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _message = null;
      _error = null;
    });
    try {
      final count =
          await CatalogWindowsSyncExportService.exportSnapshot();
      if (!mounted) return;
      setState(() {
        _message =
            'فایل همگام‌سازی اندروید با $count رکورد ساخته شد. '
            'آن را در مخزن اندروید جایگزین فایل catalog_windows_sync.json کنید.';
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

  void _clearFilters() {
    for (final controller in [
      _translatedTitleController,
      _persianTitleController,
      _subjectsController,
      _hashtagsController,
      _bookIdController,
      _languageController,
      _authorController,
      _publisherController,
    ]) {
      controller.clear();
    }
    setState(() {
      _message = null;
      _error = null;
    });
  }

  Widget _field({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
  }) {
    return TextField(
      controller: controller,
      textDirection: TextDirection.rtl,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 19),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _filterGrid(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final columns = width >= 1050 ? 4 : width >= 720 ? 2 : 1;
    return GridView.count(
      crossAxisCount: columns,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: columns == 4 ? 3.9 : columns == 2 ? 4.5 : 5.2,
      children: [
        _field(label: 'شناسه کتاب', hint: 'مثلاً UR0001', controller: _bookIdController, icon: Icons.qr_code),
        _field(label: 'زبان / کد زبان', hint: 'English یا en', controller: _languageController, icon: Icons.language),
        _field(label: 'نویسنده / گردآورنده', hint: 'نام نویسنده', controller: _authorController, icon: Icons.person_outline),
        _field(label: 'ناشر', hint: 'نام ناشر', controller: _publisherController, icon: Icons.business_outlined),
        _field(label: 'عنوان ترجمه', hint: 'عنوان در زبان ترجمه', controller: _translatedTitleController, icon: Icons.translate),
        _field(label: 'عنوان فارسی', hint: 'عنوان فارسی کتاب', controller: _persianTitleController, icon: Icons.title),
        _field(label: 'موضوعات', hint: 'موضوع موردنظر', controller: _subjectsController, icon: Icons.category_outlined),
        _field(label: 'کلیدواژه‌ها', hint: 'کلیدواژه یا هشتگ', controller: _hashtagsController, icon: Icons.tag),
      ],
    );
  }

  Widget _notice(String text, bool error) {
    final colors = Theme.of(context).colorScheme;
    final color = error ? colors.error : colors.primary;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(.25)),
      ),
      child: Row(children: [
        Icon(error ? Icons.error_outline : Icons.check_circle_outline, color: color),
        const SizedBox(width: 10),
        Expanded(child: SelectableText(text, textDirection: TextDirection.rtl)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('خروجی اکسل کتاب‌شناسی'),
        centerTitle: false,
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1250),
                child: ListView(
                  padding: EdgeInsets.symmetric(
                    horizontal: constraints.maxWidth < 600 ? 14 : 24,
                    vertical: 16,
                  ),
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(children: [
                        Icon(Icons.table_view_rounded, size: 30, color: colors.primary),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('استخراج اطلاعات کتاب‌شناسی', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Text('فیلترها را انتخاب کنید؛ می‌توانید چند فیلتر را هم‌زمان به کار ببرید.', style: theme.textTheme.bodySmall),
                            ],
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 14),
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: colors.outlineVariant),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Icon(Icons.cloud_download_outlined, color: colors.primary),
                              const SizedBox(width: 8),
                              Expanded(child: Text('پشتیبان اکسل از اطلاعات اندروید', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold))),
                            ]),
                            const SizedBox(height: 6),
                            Text(
                              'آخرین فایل catalog_windows_sync.json را مستقیماً از شاخه main مخزن اندروید دریافت می‌کند و با قالب رسمی قابل ورود به ویندوز، فایل Excel می‌سازد. این عملیات فقط خواندنی است و پایگاه داده ویندوز را تغییر نمی‌دهد.',
                              style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: _loading ? null : _backupAndroidExcel,
                                icon: _loading
                                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                    : const Icon(Icons.download_for_offline_outlined),
                                label: const Text('دریافت مستقیم اکسل از اطلاعات اندروید'),
                                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: colors.outlineVariant),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Icon(Icons.filter_alt_outlined, color: colors.primary),
                              const SizedBox(width: 8),
                              Text('فیلترهای خروجی', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                              const Spacer(),
                              TextButton.icon(
                                onPressed: _loading ? null : _clearFilters,
                                icon: const Icon(Icons.filter_alt_off, size: 18),
                                label: const Text('پاک‌کردن فیلترها'),
                              ),
                            ]),
                            const SizedBox(height: 5),
                            Text(
                              'فیلترها به‌صورت ترکیبی اعمال می‌شوند. خالی گذاشتن یک فیلتر، محدودیتی برای آن مورد ایجاد نمی‌کند.',
                              style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                            ),
                            const SizedBox(height: 16),
                            _filterGrid(context),
                            const SizedBox(height: 16),
                            const Divider(height: 1),
                            const SizedBox(height: 14),
                            Row(children: [
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: _loading ? null : _exportExcel,
                                  icon: _loading
                                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                      : const Icon(Icons.file_download_outlined),
                                  label: Text(_loading ? 'در حال ساخت فایل...' : 'ساخت و دریافت فایل اکسل'),
                                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15)),
                                ),
                              ),
                            ]),
                            const SizedBox(height: 10),
                            Row(children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _loading ? null : _exportSyncJson,
                                  icon: _loading
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : const Icon(Icons.sync_alt),
                                  label: const Text('ساخت فایل همگام‌سازی اندروید (JSON)'),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                  ),
                                ),
                              ),
                            ]),
                            const SizedBox(height: 6),
                            Text(
                              'این فایل شامل وضعیت رکوردها نیز هست. پس از ساخت، فایل را در مخزن اندروید در مسیر assets/data/catalog_windows_sync.json جایگزین کنید.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            if (_message != null) ...[
                              const SizedBox(height: 12),
                              _notice(_message!, false),
                            ],
                            if (_error != null) ...[
                              const SizedBox(height: 12),
                              _notice(_error!, true),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'قالب رسمی Aminbookhouse حفظ می‌شود. این خروجی مخصوص مدیریت کتاب‌شناسی است و با خروجی سه‌خطی جست‌وجوی عمومی تفاوت دارد.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
