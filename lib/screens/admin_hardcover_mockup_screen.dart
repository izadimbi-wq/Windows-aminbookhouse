import 'package:flutter/material.dart';

import 'admin_book_mockup_layers_screen.dart';

/// The hardcover card reuses the approved four-layer workshop.
/// Only the shared 3D geometry switches to hardcover boards.
class AdminHardcoverMockupScreen extends StatelessWidget {
  const AdminHardcoverMockupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AdminBookMockupLayersScreen(hardcover: true);
  }
}
