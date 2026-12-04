import 'package:flutter/material.dart';
import '../data/catalog_database.dart';
import '../services/admin_auth_service.dart';
import 'catalog_screen.dart';
import 'Admine_xcelI_import_screen.dart';
import 'Admin_excel_export_screen.dart';
import 'android_release_screen.dart';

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

  // Open Android release and synchronization screen.
  void _openAndroidRelease() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AndroidReleaseScreen(),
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
