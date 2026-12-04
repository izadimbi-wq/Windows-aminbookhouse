
import 'dart:async';

import 'package:flutter/material.dart';

import '../services/windows_catalog_sync_service.dart';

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
  bool _syncing = true;
  String? _syncMessage;

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _initializeCatalog();
  }

  Future<void> _initializeCatalog() async {
    try {
      final result =
          await WindowsCatalogSyncService.instance.synchronize();

      if (!mounted) return;

      if (result != null) {
        setState(() {
          _syncMessage =
              'Catalog updated: ${result.added} added, '
              '${result.updated} updated, '
              '${result.deleted} deleted.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _syncMessage = 'Catalog synchronization failed.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _syncing = false);
        _startSplashTimer();
      }
    }
  }

  void _startSplashTimer() {
    _timer?.cancel();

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
          ? _SplashContent(
              key: const ValueKey('aminbookhouse-splash'),
              syncing: _syncing,
              message: _syncMessage,
            )
          : KeyedSubtree(
              key: const ValueKey('aminbookhouse-home'),
              child: widget.child,
            ),
    );
  }
}

class _SplashContent extends StatelessWidget {
  const _SplashContent({
    super.key,
    required this.syncing,
    this.message,
  });

  final bool syncing;
  final String? message;

  static const Color _navy = Color(0xFF0F1B29);
  static const String _artwork =
      'assets/brand/aminbookhouse_splash.png';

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
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(26),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: constraints.maxWidth,
                            maxHeight: constraints.maxHeight,
                          ),
                          child: Image.asset(
                            _artwork,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.high,
                            errorBuilder: (_, error, stackTrace) =>
                                const Icon(
                              Icons.image_not_supported_outlined,
                              color: Color(0xFFD4AF37),
                              size: 42,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (syncing)
                      const Column(
                        children: [
                          SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFFD4AF37),
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Checking catalog updates...',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ],
                      )
                    else if (message != null)
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          message!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
