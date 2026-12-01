
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/pdf_source.dart';

/// In-app PDF reader with page navigation, pinch zoom,
/// zoom controls and remembered reading position.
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

  PdfControllerPinch? _controller;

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
      final preferences =
          await SharedPreferences.getInstance();

      final savedPage =
          preferences.getInt(_progressKey) ?? 1;

      final controller = PdfControllerPinch(
        document: widget.source.open(),
        initialPage: savedPage < 1 ? 1 : savedPage,
      );

      if (!mounted) {
        controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _currentPage = savedPage < 1 ? 1 : savedPage;
        _sliderPage = _currentPage;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            'Unable to open this PDF file.';
        _isLoading = false;
      });
    }
  }

  Future<void> _savePage(int page) async {
    if (page < 1) return;

    try {
      final preferences =
          await SharedPreferences.getInstance();

      await preferences.setInt(
        _progressKey,
        page,
      );
    } catch (_) {
      // PDF reading remains available if saving fails.
    }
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
    final controller = _controller;

    if (controller == null || _pageCount < 1) {
      return;
    }

    final target = page.clamp(1, _pageCount);

    if (target == controller.page) return;

    try {
      await controller.animateToPage(
        pageNumber: target,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );
    } catch (_) {
      // Ignore temporary navigation errors.
    }
  }

  Future<void> _zoomIn() async {
    final controller = _controller;
    if (controller == null) return;

    final currentZoom = controller.zoomRatio;

    if (currentZoom >= _maxZoom) return;

    final nextZoom =
        (currentZoom * 1.25).clamp(_minZoom, _maxZoom);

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
    final controller = _controller;
    if (controller == null) return;

    final currentZoom = controller.zoomRatio;

    if (currentZoom <= _minZoom) return;

    final nextZoom =
        (currentZoom / 1.25).clamp(_minZoom, _maxZoom);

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
    final controller = _controller;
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
    final zoom = _controller?.zoomRatio ?? 1.0;
    return '${(zoom * 100).round()}%';
  }

  Widget _buildControls(BuildContext context) {
    final controller = _controller;
    final enabled =
        controller != null && _pageCount > 0;

    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surface,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            10,
            5,
            10,
            8,
          ),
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
                      value: _pageCount > 0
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
                          ? (value) =>
                              _goToPage(value.round())
                          : null,
                    ),
                  ),

                  IconButton(
                    tooltip: 'Next page',
                    onPressed: enabled &&
                            _currentPage < _pageCount
                        ? () => _goToPage(_currentPage + 1)
                        : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),

              Row(
                mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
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
                        onPressed: enabled &&
                                controller.zoomRatio > _minZoom
                            ? _zoomOut
                            : null,
                        visualDensity:
                            VisualDensity.compact,
                        icon: const Icon(Icons.remove),
                      ),

                      SizedBox(
                        width: 48,
                        child: Center(
                          child: Text(
                            _zoomText,
                            style:
                                theme.textTheme.labelSmall,
                          ),
                        ),
                      ),

                      IconButton(
                        tooltip: 'Zoom in',
                        onPressed: enabled &&
                                controller.zoomRatio < _maxZoom
                            ? _zoomIn
                            : null,
                        visualDensity:
                            VisualDensity.compact,
                        icon: const Icon(Icons.add),
                      ),

                      IconButton(
                        tooltip: 'Fit page',
                        onPressed:
                            enabled ? _fitPage : null,
                        visualDensity:
                            VisualDensity.compact,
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
    final controller = _controller;

    if (controller != null) {
      unawaited(_savePage(controller.page));
      controller.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (controller != null)
            IconButton(
              tooltip: 'Fit page',
              onPressed: _fitPage,
              icon: const Icon(Icons.fit_screen),
            ),
        ],
      ),

      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : PdfViewPinch(
                  controller: controller!,
                  scrollDirection: Axis.vertical,
                  padding: 6,
                  minScale: _minZoom,
                  maxScale: _maxZoom,
                  backgroundDecoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainer,
                  ),
                  onDocumentLoaded: (document) {
                    if (!mounted) return;

                    setState(() {
                      _pageCount = document.pagesCount;
                      _currentPage = controller.page;
                      _sliderPage = _currentPage;
                    });

                    if (_pageCount > 0 &&
                        _currentPage > _pageCount) {
                      _goToPage(_pageCount);
                    }
                  },
                  onPageChanged: _onPageChanged,
                  onDocumentError: (error) {
                    if (!mounted) return;

                    ScaffoldMessenger.of(context)
                        .showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Unable to open this PDF file.',
                        ),
                      ),
                    );
                  },
                ),

      bottomNavigationBar: controller == null
          ? null
          : _buildControls(context),
    );
  }
}
