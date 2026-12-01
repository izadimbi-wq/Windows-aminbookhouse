import 'package:flutter/material.dart';
import 'subjects_screen.dart';

/// Compatibility route for older navigation references. The former
/// Countries entry is replaced by the catalog-backed subjects index.
class CountriesScreen extends StatelessWidget {
  const CountriesScreen({super.key});

  @override
  Widget build(BuildContext context) => const SubjectsScreen();
}
