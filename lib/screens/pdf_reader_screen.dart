
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/pdf_source.dart';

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

  bool get _isWindows =>
      defaultTargetPlatform == TargetPlatform.windows;

  PdfController? _simpleController;
  PdfControllerPinch? _pinchController;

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
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedPage = preferences.getInt(_progressKey) ?? 1;
      final initialPage = savedPage < 1 ? 1 : savedPage;

      final document = widget.source.open();

      if (_isWindows) {
        _simpleController = PdfController(
          document: document,
          initialPage: initialPage,
        );
      } else {
        _pinchController = PdfControllerPinch(
          document: document,
          initialPage: initialPage,
        );
      }

      if (!mounted) return;

      setState(() {
        _currentPage = initialPage;
        _sliderPage = initialPage;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Unable to open this PDF file.\n$error';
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

  Future<void> _goToPage(int page) async {
    if (_pageCount < 1) return;

    final int target = page.clamp(1, _pageCount).toInt();

    try {
      if (_isWindows) {
        final controller = _simpleController;
        if (controller == null || target == controller.page) return;

        await controller.animateToPage(
          target,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
        );
      } else {
        final controller = _pinchController;
        if (controller == null || target == controller.page) return;

        await controller.animateToPage(
          pageNumber: target,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
        );
      }
    } catch (_) {}
  }

  Future<void> _zoomIn() async {
    final controller = _pinchController;
    if (controller == null) return;

    final current = controller.zoomRatio;
    if (current >= _maxZoom) return;

    final next = (current * 1.25).clamp(_minZoom, _maxZoom);

    try {
      final matrix = controller.value.clone()
        ..scale(next / current);

      await controller.goTo(
        destination: matrix,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    } catch (_) {}
  }

  Future<void> _zoomOut() async {
    final controller = _pinchController;
    if (controller == null) return;

    final current = controller.zoomRatio;
    if (current <= _minZoom) return;

    final next = (current / 1.25).clamp(_minZoom, _maxZoom);

    try {
      final matrix = controller.value.clone()
        ..scale(next / current);

      await controller.goTo(
        destination: matrix,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    } catch (_) {}
  }

  Future<void> _fitPage() async {
    final controller = _pinchController;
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

  void _onDocumentLoaded(PdfDocument document) {
    if (!mounted) return;

    setState(() {
      _pageCount = document.pagesCount;

      _currentPage = _isWindows
          ? (_simpleController?.page ?? 1)
          : (_pinchController?.page ?? 1);

      _sliderPage = _currentPage;
    });

    if (_pageCount > 0 && _currentPage > _pageCount) {
      _goToPage(_pageCount);
    }
  }

  void _onDocumentError(dynamic error) {
    if (!mounted) return;

    setState(() {
      _errorMessage = 'Unable to open this PDF file.\n$error';
    });
  }

  Widget _buildControls(BuildContext context) {
    final enabled = _pageCount > 0;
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
                      max: _pageCount > 1
                          ? _pageCount.toDouble()
                          : 1,
                      divisions: _pageCount > 1
                          ? _pageCount - 1
                          : null,
                      value: enabled
                          ? _sliderPage
                              .clamp(1, _pageCount)
                              .toDouble()
                          : 1,
                      onChanged: enabled
                          ? (value) {
                              setState(() {
                                _sliderPage = value.round();
                              });
                            }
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
                  if (!_isWindows)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Zoom out',
                          onPressed: enabled &&
                                  (_pinchController?.zoomRatio ?? 1) > 1
                              ? _zoomOut
                              : null,
                          icon: const Icon(Icons.remove),
                        ),
                        Text(
                          '${((_pinchController?.zoomRatio ?? 1) * 100).round()}%',
                        ),
                        IconButton(
                          tooltip: 'Zoom in',
                          onPressed: enabled &&
                                  (_pinchController?.zoomRatio ?? 1) < 8
                              ? _zoomIn
                              : null,
                          icon: const Icon(Icons.add),
                        ),
                        IconButton(
                          tooltip: 'Fit page',
                          onPressed: enabled ? _fitPage : null,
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

  @override
  void dispose() {
    final page = _isWindows
        ? (_simpleController?.page ?? _currentPage)
        : (_pinchController?.page ?? _currentPage);

    unawaited(_savePage(page));

    _simpleController?.dispose();
    _pinchController?.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (!_isWindows && _pinchController != null)
            IconButton(
              tooltip: 'Fit page',
              onPressed: _fitPage,
              icon: const Icon(Icons.fit_screen),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: SelectableText(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : _isWindows
                  ? PdfView(
                      controller: _simpleController!,
                      scrollDirection: Axis.vertical,
                      onDocumentLoaded: _onDocumentLoaded,
                      onDocumentError: _onDocumentError,
                    )
                  : PdfViewPinch(
                      controller: _pinchController!,
                      scrollDirection: Axis.vertical,
                      padding: 6,
                      minScale: _minZoom,
                      maxScale: _maxZoom,
                      backgroundDecoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme.surfaceContainer,
                      ),
                      onDocumentLoaded: _onDocumentLoaded,
                      onPageChanged: _onPageChanged,
                      onDocumentError: _onDocumentError,
                    ),
      bottomNavigationBar:
          (_simpleController == null && _pinchController == null)
              ? null
              : _buildControls(context),
    );
  }
}
