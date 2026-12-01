import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String _title =
      'کتابشناسی آثار رهبر شهید آیت الله شهید سیدعلی خامنه‌ای';
  static const String _englishTitle =
      'Bibliography of the Works of the Martyred Leader, Ayatollah Sayyid Ali Khamenei';
  static const String _version = '0.1.29';
  static const String _lastUpdated = '2026-11-30';
  static const String _aminLogo = 'assets/brand/1000175512.png';
  static const String _instituteLogo =
      'assets/brand/enghelab_eslami_institute_logo.webp';
  static final Uri _website = Uri.parse('https://doran.khamenei.ir');
  static final Uri _telegram =
      Uri.parse('https://t.me/KhameneiWorldService/5911');

  Future<void> _openLink(BuildContext context, Uri uri) async {
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('امکان باز کردن پیوند وجود ندارد.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('باز کردن پیوند ناموفق بود.')),
        );
      }
    }
  }

  Widget _logo(String path, String label, BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 112,
            child: Image.asset(
              path,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Icon(
                Icons.account_balance_outlined,
                size: 64,
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('درباره برنامه')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 12),
            Text(
              _title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _englishTitle,
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 14,
                height: 1.5,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _logo(_aminLogo, 'Amin Publication', context),
                const SizedBox(width: 18),
                _logo(_instituteLogo, 'مؤسسه انقلاب اسلامی', context),
              ],
            ),
            const SizedBox(height: 28),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.language),
                    title: const Text('doran.khamenei.ir'),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () => _openLink(context, _website),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.send_outlined),
                    title: const Text('Khamenei World Service'),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () => _openLink(context, _telegram),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Column(
                  children: [
                    _infoRow(context, 'نسخه برنامه', 'App version', _version),
                    const Divider(height: 20),
                    _infoRow(
                      context,
                      'آخرین به‌روزرسانی',
                      'Last updated',
                      _lastUpdated,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
            const Center(
              child: Text(
                '2021-2026',
                textDirection: TextDirection.ltr,
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(
    BuildContext context,
    String persianLabel,
    String englishLabel,
    String value,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(persianLabel),
              const SizedBox(height: 2),
              Text(
                englishLabel,
                textDirection: TextDirection.ltr,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(value, textDirection: TextDirection.ltr),
      ],
    );
  }
}
