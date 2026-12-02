import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../screens/admin_dashboard_screen.dart';
import '../screens/admin_login_screen.dart';

class AdminAccessHost extends StatelessWidget {
  const AdminAccessHost({
    super.key,
    required this.child,
  });

  final Widget child;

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

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.windows) {
      return child;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        Positioned(
          right: 22,
          bottom: 22,
          child: FloatingActionButton.extended(
            heroTag: 'aminbookhouse_admin_access',
            onPressed: () => _openAdmin(context),
            icon: const Icon(Icons.admin_panel_settings_outlined),
            label: const Text('Admin'),
          ),
        ),
      ],
    );
  }
}
