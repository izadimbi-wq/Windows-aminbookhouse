// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'appearance/appearance_controller.dart';
import 'screens/home_screen.dart';
import 'screens/splash_screen.dart';

class AminbookhouseApp extends StatelessWidget {
  const AminbookhouseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appAppearance,
      builder: (context, _) => MaterialApp(
        title: 'Aminbookhouse',
        debugShowCheckedModeBanner: false,
        theme: appAppearance.theme,
        home: const AminbookhouseSplashScreen(
          child: HomeScreen(),
        ),
      ),
    );
  }
}
