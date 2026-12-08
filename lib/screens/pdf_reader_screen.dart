import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/pdf_source.dart';

/// In-app PDF reader.
/// Android keeps PdfViewPinch. Windows uses PdfView with an explicit renderer.
class PdfReaderScreen extends StatefulWidget {
  const PdfReaderScreen({
    required this.title,
    required this.source,
    super.key,
  });

  final String title;
  final PdfSource source;

  @override
  State<PdfReaderScreen> createState() => _PdfReaderScreenState();
}

class _PdfReaderScreenState extends State<PdfReaderScreen> {
  static const double _minZoom = 1.0;
  static const double _maxZoom = 8.0;

  PdfControllerPinch? _androidController;
  PdfController? _windowsController;

  bool get _isWindows => defaultTargetPlatform == TargetPlatform.windows;

  int _currentPage = 1;
  int _pageCount = 0;
  int _sliderPage = 1;

  bool _isLoading = true;
  String? _errorMessage;

  String get _progressKey =>
      'aminbookhouse_pdf_page_${widget.title.trim()}';

  @override
  void initState() {
    super.initState();
    _initializeReader();
  }

  Future<void> _initializeReader() async {
    var initialPage = 1;

    try {
      final preferences = await SharedPreferences.getInstance();
      final savedPage = preferences.getInt(_progressKey) ?? 1;
      initialPage = savedPage < 1 ? 1 : savedPage;
    } catch (_) {
      initialPage = 1;
    }

    if (_isWindows) {
      PdfDocument? openedDocument;
      try {
        final document = await widget.source.open();
        openedDocument = document;

        if (!mounted) {
          await document.close();
          return;
        }

        final safeInitialPage = initialPage > document.pagesCount
            ? document.pagesCount
            : initialPage;
        final controller = PdfController(
          document: Future<PdfDocument>.value(document),
          initialPage: safeInitialPage < 1 ? 1 : safeInitialPage,
        );
        openedDocument = null;

        setState(() {
          _windowsController = controller;
          _currentPage = safeInitialPage < 1 ? 1 : safeInitialPage;
          _sliderPage = _currentPage;
          _isLoading = false;
        });
      } catch (error, stackTrace) {
        debugPrint('Windows PDF open error: $error\n$stackTrace');
        final document = openedDocument;
        if (document != null && !document.isClosed) {
          try {
            await document.close();
          } catch (_) {}
        }

        if (!mounted) return;
        setState(() {
          _errorMessage = 'Unable to open this PDF file:\n$error';
          _isLoading = false;
        });
      }
      return;
    }

    // Android opening path remains unchanged.
    try {
      final controller = PdfControllerPinch(
        document: widget.source.open(),
        initialPage: initialPage,
      );

      if (!mounted) {
        controller.dispose();
        return;
      }

      setState(() {
        _androidController = controller;
        _currentPage = initialPage;
        _sliderPage = initialPage;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Unable to open this PDF file:\n$error';
        _isLoading = false;
      });
    }
  }

  Future<void> _savePage(int page) async {
    if (page < 1) return;
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setInt(_progressKey, page);
    } catch (_) {}
  }

  void _onPageChanged(int page) {
    if (!mounted) return;
    setState(() {
      _currentPage = page;
      _sliderPage = page;
    });
    unawaited(_savePage(page));
  }

  void _onDocumentLoaded(int pagesCount) {
    if (!mounted) return;
    final controllerPage = _isWindows
        ? (_windowsController?.page ?? 1)
        : (_androidController?.page ?? 1);

    setState(() {
      _pageCount = pagesCount;
      _currentPage = controllerPage;
      _sliderPage = controllerPage;
    });

    if (pagesCount > 0 && controllerPage > pagesCount) {
      _goToPage(pagesCount);
    }
  }

  Future<void> _goToPage(int page) async {
    if (_pageCount < 1) return;
    final target = page.clamp(1, _pageCount).toInt();

    final windowsController = _windowsController;
    if (windowsController != null) {
      if (target == windowsController.page) return;
      try {
        await windowsController.animateToPage(
          target,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
        );
      } catch (error) {
        debugPrint('Windows PDF page navigation error: $error');
      }
      return;
    }

    final controller = _androidController;
    if (controller == null || target == controller.page) return;
    try {
      await controller.animateToPage(
        pageNumber: target,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );
    } catch (_) {}
  }

  Future<void> _zoomIn() async {
    final controller = _androidController;
    if (controller == null) return;
    final currentZoom = controller.zoomRatio;
    if (currentZoom >= _maxZoom) return;
    final nextZoom = (currentZoom * 1.25).clamp(_minZoom, _maxZoom);
    try {
      final matrix = controller.value.clone()
        ..scale(nextZoom / currentZoom);
      await controller.goTo(
        destination: matrix,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    } catch (_) {}
  }

  Future<void> _zoomOut() async {
    final controller = _androidController;
    if (controller == null) return;
    final currentZoom = controller.zoomRatio;
    if (currentZoom <= _minZoom) return;
    final nextZoom = (currentZoom / 1.25).clamp(_minZoom, _maxZoom);
    try {
      final matrix = controller.value.clone()
        ..scale(nextZoom / currentZoom);
      await controller.goTo(
        destination: matrix,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    } catch (_) {}
  }

  Future<void> _fitPage() async {
    final controller = _androidController;
    if (controller == null) return;
    try {
      final matrix = controller.calculatePageFitMatrix(
        pageNumber: controller.page,
      );
      if (matrix == null) return;
      await controller.goTo(
        destination: matrix,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    } catch (_) {}
  }

  String get _zoomText {
    final zoom = _androidController?.zoomRatio ?? 1.0;
    return '${(zoom * 100).round()}%';
  }

  Widget _buildAndroidControls(BuildContext context) {
    final controller = _androidController;
    final enabled = controller != null && _pageCount > 0;
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surface,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 5, 10, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Previous page',
                    onPressed: enabled && _currentPage > 1
                        ? () => _goToPage(_currentPage - 1)
                        : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Slider(
                      min: 1,
                      max: _pageCount > 1 ? _pageCount.toDouble() : 1,
                      divisions: _pageCount > 1 ? _pageCount - 1 : null,
                      value: _pageCount > 0
                          ? _sliderPage.clamp(1, _pageCount).toDouble()
                          : 1,
                      onChanged: enabled
                          ? (value) => setState(() {
                                _sliderPage = value.round();
                              })
                          : null,
                      onChangeEnd: enabled
                          ? (value) => _goToPage(value.round())
                          : null,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next page',
                    onPressed: enabled && _currentPage < _pageCount
                        ? () => _goToPage(_currentPage + 1)
                        : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    enabled
                        ? 'Page $_currentPage of $_pageCount'
                        : 'Loading pages...',
                    style: theme.textTheme.labelMedium,
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Zoom out',
                        onPressed: enabled && controller.zoomRatio > _minZoom
                            ? _zoomOut
                            : null,
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.remove),
                      ),
                      SizedBox(
                        width: 48,
                        child: Center(
                          child: Text(
                            _zoomText,
                            style: theme.textTheme.labelSmall,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Zoom in',
                        onPressed: enabled && controller.zoomRatio < _maxZoom
                            ? _zoomIn
                            : null,
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.add),
                      ),
                      IconButton(
                        tooltip: 'Fit page',
                        onPressed: enabled ? _fitPage : null,
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.fit_screen),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWindowsControls(BuildContext context) {
    final enabled = _windowsController != null && _pageCount > 0;
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surface,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Previous page',
                onPressed: enabled && _currentPage > 1
                    ? () => _goToPage(_currentPage - 1)
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Slider(
                  min: 1,
                  max: _pageCount > 1 ? _pageCount.toDouble() : 1,
                  divisions: _pageCount > 1 ? _pageCount - 1 : null,
                  value: _pageCount > 0
                      ? _sliderPage.clamp(1, _pageCount).toDouble()
                      : 1,
                  onChanged: enabled
                      ? (value) => setState(() {
                            _sliderPage = value.round();
                          })
                      : null,
                  onChangeEnd: enabled
                      ? (value) => _goToPage(value.round())
                      : null,
                ),
              ),
              IconButton(
                tooltip: 'Next page',
                onPressed: enabled && _currentPage < _pageCount
                    ? () => _goToPage(_currentPage + 1)
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
              const SizedBox(width: 8),
              Text(
                enabled
                    ? 'Page $_currentPage of $_pageCount'
                    : 'Loading pages...',
                style: theme.textTheme.labelMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    final androidController = _androidController;
    final windowsController = _windowsController;

    if (androidController != null) {
      unawaited(_savePage(androidController.page));
      androidController.dispose();
    }
    if (windowsController != null) {
      unawaited(_savePage(windowsController.page));
      windowsController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final androidController = _androidController;
    final windowsController = _windowsController;

    Widget reader;
    if (_isLoading) {
      reader = const Center(child: CircularProgressIndicator());
    } else if (_errorMessage != null) {
      reader = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SelectableText(
            _errorMessage!,
            textAlign: TextAlign.center,
          ),
        ),
      );
    } else if (_isWindows && windowsController != null) {
      reader = PdfView(
        controller: windowsController,
        scrollDirection: Axis.vertical,
        backgroundDecoration: const BoxDecoration(color: Color(0xFFE9E9E9)),
        // Explicit page rasterization: avoids relying on the package's
        // implicit page-size renderer on Windows.
        renderer: (page) => page.render(
          width: page.width * 2,
          height: page.height * 2,
        ),
        onDocumentLoaded: (document) =>
            _onDocumentLoaded(document.pagesCount),
        onPageChanged: _onPageChanged,
        onDocumentError: (error) {
          debugPrint('Windows PDF document error: $error');
          if (!mounted) return;
          setState(() {
            _errorMessage = 'Unable to render this PDF file:\n$error';
          });
        },
      );
    } else if (androidController != null) {
      reader = PdfViewPinch(
        controller: androidController,
        scrollDirection: Axis.vertical,
        padding: 6,
        minScale: _minZoom,
        maxScale: _maxZoom,
        backgroundDecoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
        ),
        onDocumentLoaded: (document) =>
            _onDocumentLoaded(document.pagesCount),
        onPageChanged: _onPageChanged,
        onDocumentError: (error) {
          if (!mounted) return;
          setState(() {
            _errorMessage = 'Unable to open this PDF file:\n$error';
          });
        },
      );
    } else {
      reader = const Center(child: Text('PDF reader is unavailable.'));
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back to book details',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text(
          widget.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (androidController != null)
            IconButton(
              tooltip: 'Fit page',
              onPressed: _fitPage,
              icon: const Icon(Icons.fit_screen),
            ),
        ],
      ),
      body: reader,
      bottomNavigationBar: _isWindows
          ? (windowsController == null
              ? null
              : _buildWindowsControls(context))
          : (androidController == null
              ? null
              : _buildAndroidControls(context)),
    );
  }
}
