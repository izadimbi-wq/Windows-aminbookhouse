
import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import '../services/admin_auth_service.dart';
import 'catalog_screen.dart';
import 'Admine_xcelI_import_screen.dart';
import 'Admin_excel_export_screen.dart';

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

  Future<void> _changePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    final formKey = GlobalKey<FormState>();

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
              Navigator.pop(
                dialogContext,
                formKey.currentState!.validate(),
              );
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );

    if (accepted == true && mounted) {
      try {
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
      }
    }

    current.dispose();
    next.dispose();
    confirm.dispose();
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
    );
  }

  void _openExcelImport() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AdminExcelImportScreen(),
      ),
    );
  }

  void _openExcelExport() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AdminExcelExportScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Administration Dashboard'),
        actions: [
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
          const SizedBox(height: 24),
          FutureBuilder<_DashboardStats>(
            future: _stats,
            builder: (context, snapshot) {
              if (snapshot.connectionState !=
                  ConnectionState.done) {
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

              final stats = snapshot.data!;

              return LayoutBuilder(
                builder: (context, constraints) {
                  final columns =
                      constraints.maxWidth >= 700 ? 2 : 1;

                  return GridView.count(
                    shrinkWrap: true,
                    physics:
                        const NeverScrollableScrollPhysics(),
                    crossAxisCount: columns,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio:
                        columns == 2 ? 2.8 : 3.8,
                    children: [
                      _StatCard(
                        title: 'Bibliography Records',
                        value: stats.books.toString(),
                        icon: Icons.menu_book_outlined,
                        color: colors.primary,
                      ),
                      _StatCard(
                        title: 'Languages',
                        value: stats.languages.toString(),
                        icon: Icons.translate_outlined,
                        color: colors.tertiary,
                      ),
                    ],
                  );
                },
              );
            },
          ),
          const SizedBox(height: 28),
          Text(
            'Administration Modules',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          _ModuleCard(
            icon: Icons.library_books_outlined,
            title: 'Book Records',
            subtitle: 'Browse and search records (read-only)',
            onTap: _openBookRecords,
          ),
          _ModuleCard(
            icon: Icons.file_download_outlined,
            title: 'Excel Export',
            subtitle: 'Export the complete bibliography to editable Excel',
            onTap: _openExcelExport,
          ),
          _ModuleCard(
            icon: Icons.table_view_outlined,
            title: 'Excel Import',
            subtitle: 'Preview, validate and import an .xlsx file',
            onTap: _openExcelImport,
          ),
          const _ModuleCard(
            icon: Icons.backup_outlined,
            title: 'Backup and Restore',
            subtitle: 'Local backup and recovery',
          ),
          const _ModuleCard(
            icon: Icons.category_outlined,
            title: 'Languages, Subjects and Hashtags',
            subtitle: 'Catalog vocabulary management',
          ),
          const _ModuleCard(
            icon: Icons.settings_outlined,
            title: 'Application Settings',
            subtitle: 'Language and application preferences',
          ),
          const SizedBox(height: 16),
          const Text(
            'Book ID and Record ID are protected and '
            'will not be modified by this administration phase.',
          ),
        ],
      ),
    );
  }
}

class _DashboardStats {
  const _DashboardStats(this.books, this.languages);

  final int books;
  final int languages;
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withOpacity(0.12),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title),
                  const SizedBox(height: 6),
                  Text(
                    value,
                    style: Theme.of(context)
                        .textTheme
                        .headlineMedium
                        ?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: Icon(
          onTap == null
              ? Icons.lock_outline
              : Icons.chevron_right,
        ),
        onTap: onTap,
      ),
    );
  }
}
