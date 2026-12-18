import 'package:flutter/material.dart';

/// Independent workspace for hard-cover book mockups.
///
/// This screen intentionally does not reuse or modify the approved paperback
/// four-layer workshop. Hardcover geometry (boards, page block, hinge and
/// rounded/flat spine) will be implemented here as a separate workflow.
class AdminHardcoverMockupScreen extends StatelessWidget {
  const AdminHardcoverMockupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hardcover Book Mockup Workshop'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.auto_awesome_motion_rounded,
                    size: 52,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Hardcover Mockup',
                    style: theme.textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'این کارگاه مستقل برای طراحی موکاپ جلد سخت است. '
                    'هندسه جلد سخت، تخته‌های جلد، بلوک صفحات، لولا و عطف '
                    'در همین بخش پیاده‌سازی خواهد شد.',
                    style: theme.textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'کارگاه چهارلایه شومیز و سه کارگاه دیگر مستقل باقی می‌مانند.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
