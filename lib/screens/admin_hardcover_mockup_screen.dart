import 'package:flutter/material.dart';

import 'admin_book_mockup_screen.dart';

/// Dedicated hardcover workspace.
///
/// The shared 3D renderer remains the single source of truth for book
/// geometry. This route opens it in hardcover-only mode, without exposing
/// the paperback selector or changing the approved paperback workshop.
class AdminHardcoverMockupScreen extends StatelessWidget {
  const AdminHardcoverMockupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AdminBookMockupScreen(hardcoverOnly: true);
  }
}
