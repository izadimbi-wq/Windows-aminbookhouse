
import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import '../services/admin_auth_service.dart';
import 'catalog_screen.dart';
import 'admine_xcelI_import_screen.dart';
import 'admin_new_record_screen.dart';
import 'Admin_excel_export_screen.dart';
import 'android_release_screen.dart';
import 'admin_book_mockup_layers_screen.dart';
import 'admin_hardcover_mockup_screen.dart';
import 'admin_epub_workshop_screen.dart';
import 'admin_audio_workshop_screen.dart';
import 'book_attachment_management_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState
    extends State<AdminDashboardScreen> {
  late Future<_DashboardStats> _stats;

  @override
  void initState() {
    super.initState();
    _stats = _loadStats();
  }

  Future<_DashboardStats> _loadStats() async {
    final results = await Future.wait([
      CatalogDatabase.instance.getBooks(),
      CatalogDatabase.instance.getLanguages(),
    ]);

    return _DashboardStats(
      (results[0] as List).length,
      (results[1] as List).length,
    );
  }

  Future<void> _refreshStats() async {
    setState(() {
      _stats = _loadStats();
    });

    await _stats;
  }

  Future<void> _changePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    final formKey = GlobalKey<FormState>();

    try {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Change Administrator Password'),
          content: Form(
            key: formKey,
            child: SizedBox(
              width: 380,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: current,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Current password',
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Enter current password.';
                      }
                      return null;
                    },
                  ),
                  TextFormField(
                    controller: next,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'New password',
                    ),
                    validator: (value) {
                      if (value == null || value.length < 10) {
                        return 'At least 10 characters required.';
                      }
                      return null;
                    },
                  ),
                  TextFormField(
                    controller: confirm,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Confirm new password',
                    ),
                    validator: (value) {
                      if (value != next.text) {
                        return 'Passwords do not match.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Update'),
            ),
          ],
        ),
      );

      if (accepted != true || !mounted) return;

      await AdminAuthService.changePassword(
        current.text,
        next.text,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password updated successfully.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Bad state: ', ''),
          ),
        ),
      );
    } finally {
      current.dispose();
      next.dispose();
      confirm.dispose();
    }
  }

  void _logout() {
    Navigator.of(context).popUntil(
      (route) => route.isFirst,
    );
  }

  void _openBookManagement() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Book Management'),
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.library_books_rounded),
                title: const Text('Book Records'),
                subtitle: const Text('Browse and search existing catalog records.'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _openBookRecords();
                },
              ),
              ListTile(
                leading: const Icon(Icons.add_circle_outline_rounded),
                title: const Text('Add New Record'),
                subtitle: const Text('Create a new bibliographic edition record.'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _openNewRecord();
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit_note_rounded),
                title: const Text('Edit Existing Record'),
                subtitle: const Text('Find a record by Book ID and edit its bibliographic details.'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _openEditRecord();
                },
              ),
              ListTile(
                leading: const Icon(Icons.file_upload_rounded),
                title: const Text('Import Excel'),
                subtitle: const Text('Validate, preview and import catalog records.'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _openExcelImport();
                },
              ),
              ListTile(
                leading: const Icon(Icons.file_download_rounded),
                title: const Text('Export Excel'),
                subtitle: const Text('Export catalog records to an Excel workbook.'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _openExcelExport();
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _openBookRecords() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const CatalogScreen(),
      ),
    ).then((_) {
      if (mounted) _refreshStats();
    });
  }

  void _openNewRecord() {
    Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => const AdminNewRecordScreen(),
      ),
    ).then((created) {
      if (created == true && mounted) _refreshStats();
    });
  }

  Future<void> _openEditRecord() async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    try {
      final bookId = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('ویرایش رکورد'),
          content: SizedBox(
            width: 380,
            child: Form(
              key: formKey,
              child: TextFormField(
                controller: controller,
                autofocus: true,
                textDirection: TextDirection.ltr,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Book ID',
                  hintText: 'مثلاً UR0001',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final id = (value ?? '').trim().toUpperCase();
                  return RegExp(r'^[A-Z]{2,8}\\d{4}
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AdminExcelImportScreen(),
      ),
    ).then((_) {
      if (mounted) _refreshStats();
    });
  }

  void _openExcelExport() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AdminExcelExportScreen(),
      ),
    );
  }

  void _openAndroidRelease() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AndroidReleaseScreen(),
      ),
    );
  }

  void _openBookMockupLayers() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AdminBookMockupLayersScreen(),
      ),
    );
  }

  void _openHardcoverMockup() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AdminHardcoverMockupScreen(),
      ),
    );
  }

  void _openEpubWorkshop() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AdminEpubWorkshopScreen(),
      ),
    );
  }

  void _openAudioWorkshop() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AdminAudioWorkshopScreen(),
      ),
    );
  }

void _openAttachmentManagement() {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => const BookAttachmentManagementScreen(),
    ),
  );
}
  
  void _openWorkshops() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Production Workshops'),
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.auto_awesome_motion_rounded),
                title: const Text('Hardcover Book Mockup'),
                subtitle: const Text('Dedicated workshop for hard-cover book mockups.'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _openHardcoverMockup();
                },
              ),
              ListTile(
                leading: const Icon(Icons.layers_rounded),
                title: const Text('Four-Layer Book Mockup'),
                subtitle: const Text('Build a mockup from four independent cover and spine images.'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _openBookMockupLayers();
                },
              ),
              ListTile(
                leading: const Icon(Icons.menu_book_rounded),
                title: const Text('EPUB Conversion Workshop'),
                subtitle: const Text('Convert book documents to EPUB.'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _openEpubWorkshop();
                },
              ),
              ListTile(
                leading: const Icon(Icons.headphones_rounded),
                title: const Text('Audio Workshop'),
                subtitle: const Text('Manage and prepare audio files.'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _openAudioWorkshop();
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _dashboardCard({
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
    Color? color,
  }) {
    final theme = Theme.of(context);
    final accent = color ?? theme.colorScheme.primary;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 178,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: accent.withAlpha(22),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accent, size: 24),
              ),
              const SizedBox(height: 12),
              Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(title, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(description, textAlign: TextAlign.center, maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            height: 1.2)),
                  ],
                ),
              const SizedBox(height: 8),
              Icon(Icons.arrow_forward_rounded, size: 16,
                  color: theme.colorScheme.onSurfaceVariant),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _statisticsCard(String title, String value, IconData icon,
      {required Color accent}) {
    final theme = Theme.of(context);
    return Expanded(
      child: Card(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: accent.withAlpha(13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: BorderSide(color: accent.withAlpha(45)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: accent.withAlpha(25),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: accent, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(value, style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800, height: 1)),
                  const SizedBox(height: 4),
                  Text(title, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _sectionHeading(String title, String subtitle) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 19),
      child: Row(children: [
        Container(width: 4, height: 27,
            decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800)),
            Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant)),
          ]),
        ),
      ]),
    );
  }

  Widget _dashboardGrid(List<Widget> cards) {
    return LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth >= 1200 ? 3 : constraints.maxWidth >= 650 ? 2 : 1;
      const gap = 12.0;
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: cards.map((card) => SizedBox(width: width, child: card))
            .toList(),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Administration Dashboard'),
        actions: [
          IconButton(tooltip: 'Refresh statistics', onPressed: _refreshStats,
              icon: const Icon(Icons.refresh_rounded)),
          IconButton(tooltip: 'Change password', onPressed: _changePassword,
              icon: const Icon(Icons.password_rounded)),
          IconButton(tooltip: 'Sign out', onPressed: _logout,
              icon: const Icon(Icons.logout_rounded)),
          const SizedBox(width: 8),
        ],
      ),
      body: ColoredBox(
        color: scheme.surface,
        child: LayoutBuilder(builder: (context, viewport) {
          final horizontal = viewport.maxWidth >= 1100 ? 28.0 : 18.0;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(horizontal, 18, horizontal, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Image.asset('assets/brand/1000175512.png',
                        width: 54, height: 54, fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Icon(Icons.local_library_rounded,
                          size: 42, color: scheme.primary)),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Aminbookhouse', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                          Text('Manage your digital library', style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                        ])),
                      Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                        decoration: BoxDecoration(color: scheme.secondaryContainer, borderRadius: BorderRadius.circular(20)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.computer_rounded, size: 15, color: scheme.onSecondaryContainer),
                          const SizedBox(width: 6),
                          Text('LOCAL DATABASE', style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSecondaryContainer, fontWeight: FontWeight.w800)),
                        ])),
                    ]),
                    const SizedBox(height: 16),
                    FutureBuilder<_DashboardStats>(
                      future: _stats,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const SizedBox(height: 76,
                              child: Center(child: CircularProgressIndicator()));
                        }
                        if (snapshot.hasError) {
                          return Card(child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Text(
                                'Could not read local database: \${snapshot.error}'),
                          ));
                        }
                        final stats = snapshot.data;
                        if (stats == null) {
                          return const Text('No statistics available.');
                        }
                        return Row(children: [
                          _statisticsCard('Books in catalog',
                              stats.books.toString(), Icons.menu_book_rounded,
                              accent: Colors.blue.shade700),
                          const SizedBox(width: 12),
                          _statisticsCard('Available languages',
                              stats.languages.toString(), Icons.language_rounded,
                              accent: Colors.green.shade700),
                        ]);
                      },
                    ),
                    _sectionHeading('Catalog Management',
                        'Core catalog records and data operations'),
                    _dashboardGrid([
                      _dashboardCard(icon: Icons.library_books_rounded,
                        title: 'Manage Book Records',
                        description: 'Browse records, import and export the catalog.',
                        onTap: _openBookManagement, color: Colors.blue),
                      _dashboardCard(icon: Icons.attach_file_rounded,
                        title: 'Book Attachment Management',
                        description: 'Manage cover, text and audiobook files; scan by BookID.',
                        onTap: _openAttachmentManagement, color: Colors.teal),
                      _dashboardCard(icon: Icons.phone_android_rounded,
                        title: 'Android Release and Synchronization',
                        description: 'Prepare updated catalog data and manage Android release information.',
                        onTap: _openAndroidRelease, color: Colors.teal),
                      _dashboardCard(icon: Icons.widgets_rounded,
                        title: 'Workshops',
                        description: 'Open the mockup, EPUB and audio workshops.',
                        onTap: _openWorkshops, color: Colors.deepPurple),
                    ]),
                    const SizedBox(height: 18),
                    Card(
                      elevation: 0,
                      color: scheme.surfaceContainerHighest,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15)),
                      child: const Padding(
                        padding: EdgeInsets.all(15),
                        child: Row(children: [
                          Icon(Icons.account_tree_outlined),
                          SizedBox(width: 12),
                          Expanded(child: Text(
                            'Workflow: Import and validate Excel → update the Windows catalog → prepare Android synchronization → publish and build the Android app.',
                            style: TextStyle(height: 1.3),
                          )),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _DashboardStats {
  const _DashboardStats(
    this.books,
    this.languages,
  );

  final int books;
  final int languages;
}
).hasMatch(id)
                      ? null
                      : 'شناسه را مانند UR0001 وارد کنید.';
                },
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, controller.text.trim().toUpperCase());
                }
              },
              child: const Text('جست‌وجو'),
            ),
          ],
        ),
      );
      if (bookId == null || !mounted) return;

      final book = await CatalogDatabase.instance.getBook(bookId);
      if (!mounted) return;
      if (book == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('رکوردی با شناسه $bookId پیدا نشد.')),
        );
        return;
      }

      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => AdminNewRecordScreen(book: book),
        ),
      );
      if (saved == true && mounted) await _refreshStats();
    } finally {
      controller.dispose();
    }
  }

  void _openExcelImport() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AdminExcelImportScreen(),
      ),
    ).then((_) {
      if (mounted) _refreshStats();
    });
  }

  void _openExcelExport() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AdminExcelExportScreen(),
      ),
    );
  }

  void _openAndroidRelease() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AndroidReleaseScreen(),
      ),
    );
  }

  void _openBookMockupLayers() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AdminBookMockupLayersScreen(),
      ),
    );
  }

  void _openHardcoverMockup() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AdminHardcoverMockupScreen(),
      ),
    );
  }

  void _openEpubWorkshop() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AdminEpubWorkshopScreen(),
      ),
    );
  }

  void _openAudioWorkshop() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AdminAudioWorkshopScreen(),
      ),
    );
  }

void _openAttachmentManagement() {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => const BookAttachmentManagementScreen(),
    ),
  );
}
  
  void _openWorkshops() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Production Workshops'),
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.auto_awesome_motion_rounded),
                title: const Text('Hardcover Book Mockup'),
                subtitle: const Text('Dedicated workshop for hard-cover book mockups.'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _openHardcoverMockup();
                },
              ),
              ListTile(
                leading: const Icon(Icons.layers_rounded),
                title: const Text('Four-Layer Book Mockup'),
                subtitle: const Text('Build a mockup from four independent cover and spine images.'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _openBookMockupLayers();
                },
              ),
              ListTile(
                leading: const Icon(Icons.menu_book_rounded),
                title: const Text('EPUB Conversion Workshop'),
                subtitle: const Text('Convert book documents to EPUB.'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _openEpubWorkshop();
                },
              ),
              ListTile(
                leading: const Icon(Icons.headphones_rounded),
                title: const Text('Audio Workshop'),
                subtitle: const Text('Manage and prepare audio files.'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _openAudioWorkshop();
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _dashboardCard({
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
    Color? color,
  }) {
    final theme = Theme.of(context);
    final accent = color ?? theme.colorScheme.primary;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 178,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: accent.withAlpha(22),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accent, size: 24),
              ),
              const SizedBox(height: 12),
              Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(title, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(description, textAlign: TextAlign.center, maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            height: 1.2)),
                  ],
                ),
              const SizedBox(height: 8),
              Icon(Icons.arrow_forward_rounded, size: 16,
                  color: theme.colorScheme.onSurfaceVariant),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _statisticsCard(String title, String value, IconData icon,
      {required Color accent}) {
    final theme = Theme.of(context);
    return Expanded(
      child: Card(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: accent.withAlpha(13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: BorderSide(color: accent.withAlpha(45)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: accent.withAlpha(25),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: accent, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(value, style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800, height: 1)),
                  const SizedBox(height: 4),
                  Text(title, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _sectionHeading(String title, String subtitle) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 19),
      child: Row(children: [
        Container(width: 4, height: 27,
            decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800)),
            Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant)),
          ]),
        ),
      ]),
    );
  }

  Widget _dashboardGrid(List<Widget> cards) {
    return LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth >= 1200 ? 3 : constraints.maxWidth >= 650 ? 2 : 1;
      const gap = 12.0;
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: cards.map((card) => SizedBox(width: width, child: card))
            .toList(),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Administration Dashboard'),
        actions: [
          IconButton(tooltip: 'Refresh statistics', onPressed: _refreshStats,
              icon: const Icon(Icons.refresh_rounded)),
          IconButton(tooltip: 'Change password', onPressed: _changePassword,
              icon: const Icon(Icons.password_rounded)),
          IconButton(tooltip: 'Sign out', onPressed: _logout,
              icon: const Icon(Icons.logout_rounded)),
          const SizedBox(width: 8),
        ],
      ),
      body: ColoredBox(
        color: scheme.surface,
        child: LayoutBuilder(builder: (context, viewport) {
          final horizontal = viewport.maxWidth >= 1100 ? 28.0 : 18.0;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(horizontal, 18, horizontal, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Image.asset('assets/brand/1000175512.png',
                        width: 54, height: 54, fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Icon(Icons.local_library_rounded,
                          size: 42, color: scheme.primary)),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Aminbookhouse', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                          Text('Manage your digital library', style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                        ])),
                      Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                        decoration: BoxDecoration(color: scheme.secondaryContainer, borderRadius: BorderRadius.circular(20)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.computer_rounded, size: 15, color: scheme.onSecondaryContainer),
                          const SizedBox(width: 6),
                          Text('LOCAL DATABASE', style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSecondaryContainer, fontWeight: FontWeight.w800)),
                        ])),
                    ]),
                    const SizedBox(height: 16),
                    FutureBuilder<_DashboardStats>(
                      future: _stats,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const SizedBox(height: 76,
                              child: Center(child: CircularProgressIndicator()));
                        }
                        if (snapshot.hasError) {
                          return Card(child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Text(
                                'Could not read local database: \${snapshot.error}'),
                          ));
                        }
                        final stats = snapshot.data;
                        if (stats == null) {
                          return const Text('No statistics available.');
                        }
                        return Row(children: [
                          _statisticsCard('Books in catalog',
                              stats.books.toString(), Icons.menu_book_rounded,
                              accent: Colors.blue.shade700),
                          const SizedBox(width: 12),
                          _statisticsCard('Available languages',
                              stats.languages.toString(), Icons.language_rounded,
                              accent: Colors.green.shade700),
                        ]);
                      },
                    ),
                    _sectionHeading('Catalog Management',
                        'Core catalog records and data operations'),
                    _dashboardGrid([
                      _dashboardCard(icon: Icons.library_books_rounded,
                        title: 'Manage Book Records',
                        description: 'Browse records, import and export the catalog.',
                        onTap: _openBookManagement, color: Colors.blue),
                      _dashboardCard(icon: Icons.attach_file_rounded,
                        title: 'Book Attachment Management',
                        description: 'Manage cover, text and audiobook files; scan by BookID.',
                        onTap: _openAttachmentManagement, color: Colors.teal),
                      _dashboardCard(icon: Icons.phone_android_rounded,
                        title: 'Android Release and Synchronization',
                        description: 'Prepare updated catalog data and manage Android release information.',
                        onTap: _openAndroidRelease, color: Colors.teal),
                      _dashboardCard(icon: Icons.widgets_rounded,
                        title: 'Workshops',
                        description: 'Open the mockup, EPUB and audio workshops.',
                        onTap: _openWorkshops, color: Colors.deepPurple),
                    ]),
                    const SizedBox(height: 18),
                    Card(
                      elevation: 0,
                      color: scheme.surfaceContainerHighest,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15)),
                      child: const Padding(
                        padding: EdgeInsets.all(15),
                        child: Row(children: [
                          Icon(Icons.account_tree_outlined),
                          SizedBox(width: 12),
                          Expanded(child: Text(
                            'Workflow: Import and validate Excel → update the Windows catalog → prepare Android synchronization → publish and build the Android app.',
                            style: TextStyle(height: 1.3),
                          )),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _DashboardStats {
  const _DashboardStats(
    this.books,
    this.languages,
  );

  final int books;
  final int languages;
}
