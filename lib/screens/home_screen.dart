import 'package:flutter/material.dart';

import '../appearance/appearance_controller.dart';
import '../data/catalog_database.dart';
import '../services/catalog_export_service.dart';
import '../widgets/category_tile.dart';
import 'about_screen.dart';
import 'advanced_search_screen.dart';
import 'appearance_settings_screen.dart';
import 'catalog_screen.dart';
import 'language_screen.dart';
import 'subjects_screen.dart';
import 'creators_screen.dart';
import 'admin_dashboard_screen.dart';
import 'admin_login_screen.dart';
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _version = '0.1.29';
  static const _logo = 'assets/brand/1000175512.png';
  static const _navy = Color(0xFF17324D);
  static const _teal = Color(0xFF168A91);
  static const _orange = Color(0xFFE6A23C);

  void _openCatalog(BuildContext context, {String query = ''}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CatalogScreen(initialQuery: query),
      ),
    );
  }

  void _openAppearance(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AppearanceSettingsScreen(controller: appAppearance),
      ),
    );
  }
Future<void> _openAdmin(BuildContext context) async {
  final authenticated = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      builder: (_) => const AdminLoginScreen(),
    ),
  );

  if (authenticated != true || !context.mounted) return;

  await Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => const AdminDashboardScreen(),
    ),
  );
}
  void _showAbout(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
    );
  }

  Future<void> _exportAll(BuildContext context, String action) async {
    try {
      final books = await CatalogDatabase.instance.getBooks();
      if (!context.mounted) return;

      if (books.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('There are no records to export.')),
        );
        return;
      }

      switch (action) {
        case 'excel':
          await CatalogExportService.saveExcel(books);
          break;
        case 'pdf':
          await CatalogExportService.savePdf(books);
          break;
        case 'print':
          await CatalogExportService.printResults(books);
          break;
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Report could not be created: $error')),
        );
      }
    }
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              margin: EdgeInsets.zero,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [_navy, _teal],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Image.asset(
                    _logo,
                    height: 48,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.menu_book, size: 42, color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Aminbookhouse',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                  const Text(
                    'Version $_version',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home_outlined),
              title: const Text('Home'),
              onTap: () => Navigator.pop(context),
            ),
            ExpansionTile(
              leading: const Icon(Icons.assessment_outlined),
              title: const Text('Reports & Export'),
              children: [
                ListTile(
                  contentPadding:
                      const EdgeInsetsDirectional.only(start: 72, end: 16),
                  leading: const Icon(Icons.table_chart_outlined),
                  title: const Text('Excel Export'),
                  onTap: () {
                    Navigator.pop(context);
                    _exportAll(context, 'excel');
                  },
                ),
                ListTile(
                  contentPadding:
                      const EdgeInsetsDirectional.only(start: 72, end: 16),
                  leading: const Icon(Icons.picture_as_pdf_outlined),
                  title: const Text('PDF Export'),
                  onTap: () {
                    Navigator.pop(context);
                    _exportAll(context, 'pdf');
                  },
                ),
                ListTile(
                  contentPadding:
                      const EdgeInsetsDirectional.only(start: 72, end: 16),
                  leading: const Icon(Icons.print_outlined),
                  title: const Text('Print'),
                  onTap: () {
                    Navigator.pop(context);
                    _exportAll(context, 'print');
                  },
                ),
              ],
            ),
            ListTile(
              leading: const Icon(Icons.palette_outlined),
              title: const Text('Settings'),
              onTap: () {
                Navigator.pop(context);
                _openAppearance(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('About'),
              subtitle: const Text('Last updated: 2026-11-29'),
              onTap: () {
                Navigator.pop(context);
                _showAbout(context);
              },
            ),
          ListTile(
  leading: const Icon(Icons.admin_panel_settings_outlined),
  title: const Text('Admin Panel'),
  subtitle: const Text('Administration and data management'),
  onTap: () {
    Navigator.pop(context);
    _openAdmin(context);
  },
),
            const Divider(),
            ListTile(
              leading: Icon(
                appAppearance.isNight
                    ? Icons.wb_sunny_outlined
                    : Icons.dark_mode_outlined,
              ),
              title: Text(appAppearance.isNight ? 'Day Mode' : 'Night Mode'),
              onTap: () => appAppearance.toggleMode(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBrandHeader(BuildContext context, bool compact) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 18 : 26,
        vertical: compact ? 16 : 22,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [_navy, _teal],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.16),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: compact ? 58 : 72,
            height: compact ? 58 : 72,
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.96),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Image.asset(
              _logo,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.menu_book,
                color: _navy,
                size: 38,
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AMINBOOKHOUSE',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: compact ? 1.1 : 1.8,
                    fontSize: compact ? 19 : 24,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Digital Bibliography Library',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.88),
                    fontSize: compact ? 12 : 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Explore translated publications across languages.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.76),
                    fontSize: compact ? 11 : 12,
                  ),
                ),
              ],
            ),
          ),
          if (!compact)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.13),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Colors.white24),
              ),
              child: const Text(
                'LIBRARY',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 58,
        automaticallyImplyLeading: false,
        leading: Builder(
          builder: (ctx) => IconButton(
            tooltip: 'Open navigation menu',
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        titleSpacing: 0,
        title: const Text(
          'Aminbookhouse',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        actions: [
          IconButton(
            tooltip: 'Appearance settings',
            onPressed: () => _openAppearance(context),
            icon: const Icon(Icons.palette_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: _buildDrawer(context),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final compact = width < 720;
            final desktop = width >= 1050;
            final columns = desktop ? 4 : width >= 560 ? 2 : 1;

            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 16 : 28,
                    vertical: compact ? 14 : 22,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildBrandHeader(context, compact),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Explore the Library',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            'Version $_version',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText:
                              'Search titles, authors, translators, editors...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: const Icon(Icons.arrow_forward_rounded),
                          filled: true,
                          isDense: false,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 16,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        onSubmitted: (value) =>
                            _openCatalog(context, query: value),
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const AdvancedSearchScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.manage_search, size: 19),
                          label: const Text('Advanced Search'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Browse by category',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      GridView(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                          childAspectRatio:
                              columns == 4 ? 1.95 : columns == 2 ? 2.25 : 4.2,
                        ),
                        children: [
                          CategoryTile(
                            icon: Icons.menu_book_rounded,
                            title: 'Books',
                            onTap: () => _openCatalog(context),
                          ),
                          CategoryTile(
                            icon: Icons.translate_rounded,
                            title: 'Languages',
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const LanguageScreen(),
                                ),
                              );
                            },
                          ),
                          CategoryTile(
                            icon: Icons.tag_rounded,
                            title: 'Subjects & Keywords',
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const SubjectsScreen(),
                                ),
                              );
                            },
                          ),
                          CategoryTile(
                            icon: Icons.people_alt_rounded,
                            title: 'Creators & Contributors',
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const CreatorsScreen(),
                                ),
                              );
                            },
                          ),
                          CategoryTile(
                            icon: Icons.manage_search_rounded,
                            title: 'Advanced Search',
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const AdvancedSearchScreen(),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest
                              .withOpacity(0.55),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: Theme.of(context)
                                .colorScheme
                                .outlineVariant
                                .withOpacity(0.55),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.library_books_outlined,
                              color: _teal,
                              size: 25,
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'Browse the catalog and explore bibliographic records of translated books.',
                                style: TextStyle(fontSize: 13),
                              ),
                            ),
                            Icon(
                              Icons.auto_awesome,
                              color: _orange.withOpacity(0.95),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
