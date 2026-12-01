import 'package:flutter/material.dart';
import 'subjects_screen.dart';

/// Compatibility route: the former empty Articles section now opens the
/// real, catalog-backed subjects and hashtags index. No fictional articles
/// or article records are created.
class ArticlesScreen extends StatelessWidget {
  const ArticlesScreen({super.key});

  @override
  Widget build(BuildContext context) => const SubjectsScreen();
}
