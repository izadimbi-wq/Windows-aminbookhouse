import 'dart:async';

import 'package:flutter/material.dart';

/// Displays the Aminbookhouse splash artwork, then reveals the existing
/// home screen widget without changing its implementation.
class AminbookhouseSplashScreen extends StatefulWidget {
  const AminbookhouseSplashScreen({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  State<AminbookhouseSplashScreen> createState() =>
      _AminbookhouseSplashScreenState();
}

class _AminbookhouseSplashScreenState
    extends State<AminbookhouseSplashScreen> {
  bool _showSplash = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) {
        setState(() => _showSplash = false);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 650),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: _showSplash
          ? const _SplashContent(key: ValueKey('aminbookhouse-splash'))
          : KeyedSubtree(
              key: const ValueKey('aminbookhouse-home'),
              child: widget.child,
            ),
    );
  }
}

class _SplashContent extends StatelessWidget {
  const _SplashContent({super.key});

  static const Color _navy = Color(0xFF0F1B29);
  static const String _artwork = 'assets/brand/aminbookhouse_splash.png';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(26),
                  clipBehavior: Clip.antiAlias,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth,
                      maxHeight: constraints.maxHeight,
                    ),
                    child: Image.asset(
                      _artwork,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                      errorBuilder: (_, error, stackTrace) => const Center(
                        child: Icon(
                          Icons.image_not_supported_outlined,
                          color: Color(0xFFD4AF37),
                          size: 42,
                        ),
                      ),
                    ),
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
