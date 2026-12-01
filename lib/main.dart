// The current Material UI package does not re-export all Flutter Material APIs.
// Keep the stable Flutter Material library until the migration is fully supported.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'app.dart';

/// Application entry point.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AminbookhouseApp());
}
