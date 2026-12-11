
import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import '../services/admin_auth_service.dart';
import 'catalog_screen.dart';
import 'admine_xcelI_import_screen.dart';
import 'Admin_excel_export_screen.dart';
import 'android_release_screen.dart';
import 'admin_book_mockup_screen.dart';
import 'admin_epub_workshop_screen.dart';
import 'admin_cover_designer_screen.dart';
import 'admin_catalog_preview_screen.dart';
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

  void _openBookRecords() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const CatalogScreen(),
      ),
    ).then((_) {
      if (mounted) _refreshStats();
    });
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

  void _openCatalogPreview() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AdminCatalogPreviewScreen(),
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

  void _openBookMockup() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AdminBookMockupScreen(),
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

  void _openCoverDesigner() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AdminCoverDesignerScreen(),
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
  
  Widget _dashboardCard({
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
    Color? color,
  }) {
    final theme = Theme.of(context);
    final cardColor = color ?? theme.colorScheme.primary;

    return Card(
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: cardColor.withAlpha(25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 29,
                  color: cardColor,
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      description,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 17),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statisticsCard(
    String title,
    String value,
    IconData icon,
  ) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Icon(
                icon,
                size: 30,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 10),
              Text(
                value,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 5),
              Text(
                title,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Administration Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Refresh statistics',
            onPressed: _refreshStats,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Change password',
            onPressed: _changePassword,
            icon: const Icon(Icons.password),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Local Database Overview',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text(
            'Statistics are read from the database stored on this computer.',
          ),
          const SizedBox(height: 20),

          FutureBuilder<_DashboardStats>(
            future: _stats,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(30),
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              if (snapshot.hasError) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Could not read local database: ${snapshot.error}',
                    ),
                  ),
                );
              }

              final stats = snapshot.data;

              if (stats == null) {
                return const Text('No statistics available.');
              }

              return Row(
                children: [
                  _statisticsCard(
                    'Books',
                    stats.books.toString(),
                    Icons.menu_book,
                  ),
                  _statisticsCard(
                    'Languages',
                    stats.languages.toString(),
                    Icons.language,
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 30),

          Text(
            'Catalog Management',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),

          _dashboardCard(
            icon: Icons.library_books,
            title: 'Manage Book Records',
            description: 'View, add, edit and delete book records.',
            onTap: _openBookRecords,
          ),

          _dashboardCard(
            icon: Icons.auto_awesome,
            title: 'Book Cover Mockup',
            description:
                'Create a transparent PNG mockup with one standing book and three stacked books; configure spine direction and thickness.',
            onTap: _openBookMockup,
            color: Colors.deepPurple,
          ),

          _dashboardCard(
            icon: Icons.file_upload,
            title: 'Import Excel',
            description: 'Import and update catalog information from Excel.',
            onTap: _openExcelImport,
            color: Colors.green,
          ),

          _dashboardCard(
            icon: Icons.attach_file,
            title: 'Book Attachment Management',
            description: 'Select cover, text and audiobook folders, scan files by BookID and preview integrity checks.',
            onTap: _openAttachmentManagement,
            color: Colors.teal,
          ),
          
          _dashboardCard(
            icon: Icons.fact_check_outlined,
            title: 'Catalog Import Preview',
            description:
                'Preview Excel records, Book IDs and attachment folders without changing the database.',
            onTap: _openCatalogPreview,
            color: Colors.blue,
          ),

          _dashboardCard(
            icon: Icons.file_download,
            title: 'Export Excel',
            description: 'Export catalog information to Excel.',
            onTap: _openExcelExport,
            color: Colors.orange,
          ),

          const SizedBox(height: 30),

          Text(
            'Book Production Workshops',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),

          _dashboardCard(
            icon: Icons.menu_book_rounded,
            title: 'EPUB Conversion Workshop',
            description:
                'Convert DOCX book documents to EPUB locally on this computer.',
            onTap: _openEpubWorkshop,
            color: Colors.indigo,
          ),

          _dashboardCard(
            icon: Icons.design_services,
            title: 'Book Cover Design Workshop',
            description:
                'Design book front covers, back covers and spines, then export PNG or PDF.',
            onTap: _openCoverDesigner,
            color: Colors.pink,
          ),

          const SizedBox(height: 30),

          Text(
            'Android Publication',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),

          _dashboardCard(
            icon: Icons.phone_android,
            title: 'Android Release and Synchronization',
            description:
                'Prepare updated catalog data for the Android repository and manage release information.',
            onTap: _openAndroidRelease,
            color: Colors.teal,
          ),

          const SizedBox(height: 24),

          Card(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: const Padding(
              padding: EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Publication Workflow',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    '1. Import and validate the Excel catalog.',
                  ),
                  Text(
                    '2. Update the Windows catalog database.',
                  ),
                  Text(
                    '3. Prepare the Android synchronization package.',
                  ),
                  Text(
                    '4. Publish the updated information to the Android repository.',
                  ),
                  Text(
                    '5. Build the Android APK in the Aminbookhouse repository.',
                  ),
                ],
              ),
            ),
          ),
        ],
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
