import 'package:flutter/material.dart';

import '../services/admin_bibliography_export_service.dart';

/// Administrative Excel export screen.
class AdminExcelExportScreen extends StatefulWidget {
  const AdminExcelExportScreen({super.key});

  @override
  State<AdminExcelExportScreen> createState() =>
      _AdminExcelExportScreenState();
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
    _translatedTitleController.dispose();
    _persianTitleController.dispose();
    _subjectsController.dispose();
    _hashtagsController.dispose();
    _bookIdController.dispose();
    _languageController.dispose();
    _authorController.dispose();
    _publisherController.dispose();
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

  void _clearFilters() {
    _translatedTitleController.clear();
    _persianTitleController.clear();
    _subjectsController.clear();
    _hashtagsController.clear();
    _bookIdController.clear();
    _languageController.clear();
    _authorController.clear();
    _publisherController.clear();
    setState(() {
      _message = null;
      _error = null;
    });
  }

  Widget _filterField({
    required String label,
    required String hint,
    required String helper,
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
        helperText: helper,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      ),
    );
  }

  Widget _statusMessage({
    required String text,
    required bool isError,
  }) {
    final colors = Theme.of(context).colorScheme;
    final color = isError ? colors.error : colors.primary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SelectableText(
              text,
              textDirection: TextDirection.rtl,
              style: TextStyle(color: color, height: 1.6),
            ),
          ),
        ],
      ),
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
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        colors.primaryContainer,
                        colors.surfaceContainerHighest,
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: colors.surface.withOpacity(0.75),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          Icons.table_view_rounded,
                          size: 32,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'استخراج اطلاعات کتاب‌شناسی',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'رکوردها را با فیلترهای زیر محدود کنید و فایل اکسل استاندارد را بسازید.',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: colors.outlineVariant),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.filter_alt_outlined,
                                color: colors.primary),
                            const SizedBox(width: 10),
                            Text(
                              'فیلترهای خروجی',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'می‌توانید یک یا چند فیلتر را هم‌زمان وارد کنید. فیلترها به‌صورت ترکیبی اعمال می‌شوند. خالی گذاشتن همه فیلترها، تمام رکوردها را صادر می‌کند.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 22),
                        _filterField(
                          label: 'عنوان در زبان ترجمه',
                          hint: 'مثلاً Cell No. 14',
                          helper: 'جست‌وجو در عنوان ترجمه‌شده کتاب',
                          controller: _translatedTitleController,
                          icon: Icons.translate,
                        ),
                        const SizedBox(height: 18),
                        _filterField(
                          label: 'عنوان فارسی',
                          hint: 'عنوان اصلی یا فارسی اثر',
                          helper: 'جست‌وجو در عنوان فارسی اثر',
                          controller: _persianTitleController,
                          icon: Icons.title,
                        ),
                        const SizedBox(height: 18),
                        _filterField(
                          label: 'موضوعات',
                          hint: 'موضوع موردنظر',
                          helper: 'جست‌وجو در ستون موضوعات',
                          controller: _subjectsController,
                          icon: Icons.category_outlined,
                        ),
                        const SizedBox(height: 18),
                        _filterField(
                          label: 'کلیدواژه‌ها',
                          hint: 'کلیدواژه یا هشتگ',
                          helper: 'جست‌وجو در داده‌های کلیدواژه موجود',
                          controller: _hashtagsController,
                          icon: Icons.tag,
                        ),
                        const Divider(height: 32),
                        Text(
                          'فیلترهای تکمیلی',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _filterField(
                          label: 'شناسه کتاب (Book ID)',
                          hint: 'مثلاً UR0001',
                          helper: 'جست‌وجو بر اساس شناسه کتاب',
                          controller: _bookIdController,
                          icon: Icons.qr_code,
                        ),
                        const SizedBox(height: 18),
                        _filterField(
                          label: 'زبان کتاب یا کد زبان',
                          hint: 'مثلاً English یا en',
                          helper: 'جست‌وجو در نام زبان و کد زبان',
                          controller: _languageController,
                          icon: Icons.language,
                        ),
                        const SizedBox(height: 18),
                        _filterField(
                          label: 'نویسنده یا گردآورنده',
                          hint: 'نام نویسنده',
                          helper: 'جست‌وجو در نام نویسنده یا گردآورنده',
                          controller: _authorController,
                          icon: Icons.person_outline,
                        ),
                        const SizedBox(height: 18),
                        _filterField(
                          label: 'ناشر',
                          hint: 'نام ناشر',
                          helper: 'جست‌وجو در نام ناشر',
                          controller: _publisherController,
                          icon: Icons.business_outlined,
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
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
                                    : const Icon(Icons.file_download_outlined),
                                label: Text(
                                  _loading
                                      ? 'در حال ساخت فایل...'
                                      : 'دریافت فایل اکسل',
                                ),
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 16,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            OutlinedButton.icon(
                              onPressed: _loading ? null : _clearFilters,
                              icon: const Icon(Icons.filter_alt_off),
                              label: const Text('پاک‌کردن'),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_message != null) ...[
                          const SizedBox(height: 18),
                          _statusMessage(text: _message!, isError: false),
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 18),
                          _statusMessage(text: _error!, isError: true),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  elevation: 0,
                  color: colors.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'قالب رسمی Aminbookhouse_Bibliographical_Import.xlsx حفظ می‌شود. این خروجی مخصوص مدیریت کتاب‌شناسی است و با خروجی سه‌خطی جست‌وجوی عمومی تفاوت دارد.',
                            style: TextStyle(height: 1.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
