
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';

import '../models/book.dart';
import '../l10n/bibliographic_labels.dart';
import 'catalog_screen.dart';
import 'pdf_reader_screen.dart';

class BookDetailScreen extends StatefulWidget {
  const BookDetailScreen({
    required this.book,
    super.key,
  });

  final Book book;

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  Book get book => widget.book;

  late final AudioPlayer _audioPlayer;
  StreamSubscription<PlayerState>? _playerStateSubscription;
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration>? _durationSubscription;

  PlayerState _playerState = PlayerState.stopped;
  Duration _audioPosition = Duration.zero;
  Duration _audioDuration = Duration.zero;
  double _playbackRate = 1.0;
  bool _isAudioLoading = false;
  bool _isSeeking = false;

  static const Map<String, Map<String, String>> _localLabels = {
    'fa': {
      'author': 'نویسنده',
      'editor': 'ویراستار',
      'bibliography': 'اطلاعات کتاب‌شناختی',
      'subjects': 'موضوعات',
      'keywords': 'کلیدواژه‌ها',
      'readBook': 'مطالعه کتاب',
    },
    'ar': {
      'author': 'المؤلف',
      'editor': 'المحرر',
      'bibliography': 'المعلومات الببليوغرافية',
      'subjects': 'الموضوعات',
      'keywords': 'الكلمات المفتاحية',
      'readBook': 'اقرأ الكتاب',
    },
    'ur': {
      'author': 'مصنف',
      'editor': 'مدیر',
      'bibliography': 'کتابی معلومات',
      'subjects': 'موضوعات',
      'keywords': 'کلیدی الفاظ',
      'readBook': 'کتاب پڑھیں',
    },
    'ps': {
      'author': 'لیکوال',
      'editor': 'سمونګر',
      'bibliography': 'کتابتوني معلومات',
      'subjects': 'موضوعات',
      'keywords': 'کلیدي کلمې',
      'readBook': 'کتاب ولولئ',
    },
    'ku': {
      'author': 'Nivîskar',
      'editor': 'Edîtor',
      'bibliography': 'Agahiyên pirtûkê',
      'subjects': 'Mijar',
      'keywords': 'Peyvên sereke',
      'readBook': 'Pirtûkê bixwîne',
    },
    'ku-sor': {
      'author': 'نووسەر',
      'editor': 'دەستکار',
      'bibliography': 'زانیاری کتێب',
      'subjects': 'بابەتەکان',
      'keywords': 'وشە سەرەکییەکان',
      'readBook': 'خوێندنەوەی کتێب',
    },
  };

  String _label(String key) {
    final code = book.languageCode?.toLowerCase();

    return _localLabels[code]?[key] ??
        bibliographicLabel(key, book.languageCode);
  }

  String _displayLanguage() {
    switch (book.languageCode?.toLowerCase()) {
      case 'ar':
        return 'العربية';
      case 'ur':
        return 'اردو';
      case 'ps':
        return 'پښتو';
      case 'fa':
        return 'فارسی';
      case 'ku':
        return 'Kurdî';
      case 'ku-sor':
      case 'ckb':
        return 'کوردی';
      case 'en':
        return 'English';
      default:
        return book.language?.trim() ?? '';
    }
  }

  @override
  void initState() {
    super.initState();

    _audioPlayer = AudioPlayer();

    _playerStateSubscription =
        _audioPlayer.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() => _playerState = state);
    });

    _positionSubscription =
        _audioPlayer.onPositionChanged.listen((position) {
      if (!mounted || _isSeeking) return;
      setState(() => _audioPosition = position);
    });

    _durationSubscription =
        _audioPlayer.onDurationChanged.listen((duration) {
      if (!mounted) return;
      setState(() => _audioDuration = duration);
    });
  }

  @override
  void dispose() {
    _playerStateSubscription?.cancel();
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    unawaited(_audioPlayer.dispose());
    super.dispose();
  }

  Future<void> _toggleAudiobook() async {
    final assetPath = book.audiobookAssetPath;

    if (assetPath == null ||
        assetPath.isEmpty ||
        _isAudioLoading) {
      return;
    }

    if (_playerState == PlayerState.playing) {
      await _audioPlayer.pause();
      return;
    }

    if (_playerState == PlayerState.paused) {
      await _audioPlayer.resume();
      return;
    }

    setState(() => _isAudioLoading = true);

    try {
      final data = await rootBundle.load(assetPath);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );

      await _audioPlayer.play(BytesSource(bytes));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to play this audiobook.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isAudioLoading = false);
      }
    }
  }

  String _formatAudioTime(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final seconds = totalSeconds % 60;
    final totalMinutes = totalSeconds ~/ 60;
    final minutes = totalMinutes % 60;
    final hours = totalMinutes ~/ 60;

    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }

    return '$totalMinutes:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> _seekAudioBy(Duration offset) async {
    final maxMilliseconds = _audioDuration.inMilliseconds;
    if (maxMilliseconds <= 0) return;

    final target = _audioPosition + offset;
    final milliseconds = target.inMilliseconds.clamp(
      0,
      maxMilliseconds,
    );

    final position = Duration(milliseconds: milliseconds);

    await _audioPlayer.seek(position);

    if (mounted) {
      setState(() => _audioPosition = position);
    }
  }

  Future<void> _setPlaybackRate(double rate) async {
    await _audioPlayer.setPlaybackRate(rate);

    if (mounted) {
      setState(() => _playbackRate = rate);
    }
  }

  Widget _audioControls(BuildContext context) {
    final hasAudio =
        book.audiobookAssetPath?.isNotEmpty == true;

    final durationMilliseconds =
        _audioDuration.inMilliseconds;

    final safePosition = _audioPosition.inMilliseconds
        .clamp(
          0,
          durationMilliseconds > 0
              ? durationMilliseconds
              : 0,
        )
        .toDouble();

    if (!hasAudio) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 2,
            thumbShape: const RoundSliderThumbShape(
              enabledThumbRadius: 5,
            ),
            overlayShape: const RoundSliderOverlayShape(
              overlayRadius: 10,
            ),
          ),
          child: Slider(
            min: 0,
            max: durationMilliseconds > 0
                ? durationMilliseconds.toDouble()
                : 1,
            value: durationMilliseconds > 0
                ? safePosition
                : 0,
            onChangeStart: durationMilliseconds > 0
                ? (_) => setState(() => _isSeeking = true)
                : null,
            onChanged: durationMilliseconds > 0
                ? (value) {
                    setState(() {
                      _audioPosition = Duration(
                        milliseconds: value.round(),
                      );
                    });
                  }
                : null,
            onChangeEnd: durationMilliseconds > 0
                ? (value) async {
                    try {
                      await _audioPlayer.seek(
                        Duration(
                          milliseconds: value.round(),
                        ),
                      );
                    } finally {
                      if (mounted) {
                        setState(() => _isSeeking = false);
                      }
                    }
                  }
                : null,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatAudioTime(_audioPosition),
                style: Theme.of(context).textTheme.labelSmall,
              ),
              Text(
                _formatAudioTime(_audioDuration),
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Back 15 seconds',
              visualDensity: VisualDensity.compact,
              onPressed: durationMilliseconds > 0
                  ? () => _seekAudioBy(
                        const Duration(seconds: -15),
                      )
                  : null,
              icon: const Icon(Icons.replay_10),
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: _playerState == PlayerState.playing
                  ? 'Pause'
                  : 'Play',
              iconSize: 34,
              onPressed:
                  _isAudioLoading ? null : _toggleAudiobook,
              icon: _isAudioLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : Icon(
                      _playerState == PlayerState.playing
                          ? Icons.pause_circle_filled
                          : Icons.play_circle_fill,
                    ),
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Forward 15 seconds',
              visualDensity: VisualDensity.compact,
              onPressed: durationMilliseconds > 0
                  ? () => _seekAudioBy(
                        const Duration(seconds: 15),
                      )
                  : null,
              icon: const Icon(Icons.forward_10),
            ),
            const SizedBox(width: 12),
            PopupMenuButton<double>(
              tooltip: 'Playback speed',
              onSelected: _setPlaybackRate,
              itemBuilder: (context) =>
                  [0.75, 1.0, 1.25, 1.5, 2.0]
                      .map(
                        (rate) => PopupMenuItem<double>(
                          value: rate,
                          child: Text('${rate}x'),
                        ),
                      )
                      .toList(),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                ),
                child: Text(
                  '${_playbackRate}x',
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _openSearch(
    BuildContext context,
    String value, {
    String? languageCode,
    String? publicationPlace,
  }) {
    if (value.trim().isEmpty) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CatalogScreen(
          initialQuery:
              languageCode != null ||
                      publicationPlace != null
                  ? ''
                  : value.trim(),
          initialLanguageCode: languageCode,
          initialPublicationPlace: publicationPlace,
        ),
      ),
    );
  }

  Widget _linkedRow(
    BuildContext context, {
    required String label,
    required String value,
    bool rtl = false,
    bool persian = false,
    String? languageCode,
    String? publicationPlace,
  }) {
    final family = persian
        ? persianFieldFontFamily()
        : bookFontFamily(book.languageCode);

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        textDirection: persian
            ? TextDirection.rtl
            : (rtl ? TextDirection.rtl : TextDirection.ltr),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 116,
            child: Text(
              label,
              textDirection: persian
                  ? TextDirection.rtl
                  : null,
              textAlign: persian || rtl
                  ? TextAlign.right
                  : TextAlign.start,
              style: TextStyle(
                fontFamily: family,
                color: Theme.of(context)
                    .colorScheme
                    .secondary,
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: () => _openSearch(
                context,
                value,
                languageCode: languageCode,
                publicationPlace: publicationPlace,
              ),
              child: Text(
                value,
                textDirection: persian || rtl
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                textAlign: persian || rtl
                    ? TextAlign.right
                    : TextAlign.left,
                style: TextStyle(
                  fontFamily: family,
                  height: book.languageCode == 'ur'
                      ? 2.0
                      : book.languageCode == 'ps'
                          ? 1.8
                          : 1.5,
                  color: Theme.of(context)
                      .colorScheme
                      .primary,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<String> _subjectList() {
    final raw = book.subjects?.trim() ?? '';

    if (raw.isEmpty) return const [];

    return raw
        .split(RegExp(r'[,،;؛|\n\r]+'))
        .map((value) => value.replaceFirst(RegExp(r'^#+'), '').trim())
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList();
  }

  // Keywords remain stored in the existing database field.
  // This method only changes how they are displayed.
  List<String> _keywordList() {
    final raw = book.hashtags?.trim() ?? '';

    if (raw.isEmpty) return const [];

    return raw
        .split(RegExp(r'[\s,،;؛|\n\r]+'))
        .map((value) => value.replaceFirst(RegExp(r'^#+'), '').trim())
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList();
  }

  void _openPdf(BuildContext context) {
    final source = book.pdfSource;
    if (source == null) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PdfReaderScreen(
          title: book.title,
          source: source,
        ),
      ),
    );
  }

  Widget _sectionTitle(
    BuildContext context,
    String value,
    String? family,
  ) {
    return Text(
      value,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        fontFamily: family,
        fontSize: 20,
        height: 1.35,
        fontWeight: FontWeight.w500,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }

  Widget _readingOptions(BuildContext context) {
    final hasPdf = book.pdfSource != null;
    final hasAudio =
        book.audiobookAssetPath?.isNotEmpty == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasPdf)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: () => _openPdf(context),
              icon: const Icon(
                Icons.picture_as_pdf,
                size: 18,
              ),
              label: const Text('PDF'),
            ),
          ),
        if (hasPdf && hasAudio)
          const SizedBox(height: 10),
        if (hasAudio)
          _audioControls(context),
        if (!hasPdf && !hasAudio)
          const Text(
            'No reading file is available.',
            style: TextStyle(color: Colors.grey),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final code = book.languageCode?.toLowerCase();
    final direction = bookTextDirection(code);
    final rtl = direction == TextDirection.rtl;

    final family = bookFontFamily(code);
    final subjects = _subjectList();
    final keywords = _keywordList();
    final summary = book.summaryText?.trim();

    final bookId = book.catalogId?.trim().isNotEmpty == true
        ? book.catalogId!.trim()
        : 'Not assigned';

    final lineHeight = code == 'ur'
        ? 2.0
        : code == 'ps'
            ? 1.8
            : 1.5;

    final baseTheme = Theme.of(context);
    final detailTheme = baseTheme.copyWith(
      textTheme: baseTheme.textTheme.apply(
        fontFamily: family,
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book details'),
      ),
      body: Theme(
        data: detailTheme,
        child: Directionality(
          textDirection: direction,
          child: DefaultTextStyle(
            style: TextStyle(
              fontFamily: family,
              height: lineHeight,
            ),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: SizedBox(
                      width: 140,
                      height: 188,
                      child: book.coverImagePath != null &&
                              book.coverImagePath!.isNotEmpty
                          ? Image.asset(
                              book.coverImagePath!,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) =>
                                  _coverPlaceholder(),
                            )
                          : _coverPlaceholder(),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                Align(
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    textDirection: TextDirection.ltr,
                    children: [
                      const Text(
                        'Book ID:',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontFamily: 'NotoSans',
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF82796D),
                        ),
                      ),
                      const SizedBox(width: 5),
                      SelectableText(
                        bookId,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          fontFamily: 'NotoSans',
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF82796D),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                Text(
                  bibliographicLabel('title', code),
                  style: detailTheme.textTheme.labelLarge,
                ),
                const SizedBox(height: 5),
                Text(
                  book.title,
                  textDirection: direction,
                  textAlign: rtl ? TextAlign.right : TextAlign.left,
                  style: detailTheme.textTheme.headlineSmall?.copyWith(
                    fontFamily: family,
                    height: lineHeight,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                if (book.persianTitle?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: 'عنوان فارسی',
                    value: book.persianTitle!,
                    rtl: true,
                    persian: true,
                  ),

                const SizedBox(height: 16),

                _sectionTitle(
                  context,
                  _label('bibliography'),
                  family,
                ),

                if (book.language?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: bibliographicLabel('language', code),
                    value: _displayLanguage(),
                    languageCode: code,
                    rtl: rtl,
                  ),

                if (book.author?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: _label('author'),
                    value: book.author!,
                    rtl: rtl,
                  ),

                if (book.translator?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: bibliographicLabel('translator', code),
                    value: book.translator!,
                    rtl: rtl,
                  ),

                if (book.editor?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: _label('editor'),
                    value: book.editor!,
                    rtl: rtl,
                  ),

                if (book.edition?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: bibliographicLabel('edition', code),
                    value: book.edition!,
                    rtl: rtl,
                  ),

                if (book.printingNumber?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: bibliographicLabel('printingNumber', code),
                    value: book.printingNumber!,
                    rtl: rtl,
                  ),

                if (book.series?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: bibliographicLabel('series', code),
                    value: book.series!,
                    rtl: rtl,
                  ),

                if (book.volumeNumber?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: bibliographicLabel('volumeNumber', code),
                    value: book.volumeNumber!,
                    rtl: rtl,
                  ),

                if (book.publicationPlace?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: bibliographicLabel('place', code),
                    value: book.publicationPlace!,
                    publicationPlace: book.publicationPlace,
                    rtl: rtl,
                  ),

                if (book.publisher?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: bibliographicLabel('publisher', code),
                    value: book.publisher!,
                    rtl: rtl,
                  ),

                if (book.publicationYear != null)
                  _linkedRow(
                    context,
                    label: bibliographicLabel('year', code),
                    value: '${book.publicationYear}',
                  ),

                if (book.pageCount != null)
                  _linkedRow(
                    context,
                    label: bibliographicLabel('pages', code),
                    value: '${book.pageCount}',
                  ),

                // Subjects: displayed without hashtag symbols.
                if (subjects.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  _sectionTitle(
                    context,
                    _label('subjects'),
                    family,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 9,
                    children: subjects.map((subject) {
                      return ActionChip(
                        label: Text(
                          subject,
                          textDirection: direction,
                          style: TextStyle(fontFamily: family),
                        ),
                        onPressed: () => _openSearch(context, subject),
                      );
                    }).toList(),
                  ),
                ],

                // Keywords: separate from subjects.
                if (keywords.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  _sectionTitle(
                    context,
                    _label('keywords'),
                    family,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 9,
                    children: keywords.map((keyword) {
                      return ActionChip(
                        label: Text(
                          keyword,
                          textDirection: direction,
                          style: TextStyle(fontFamily: family),
                        ),
                        onPressed: () => _openSearch(context, keyword),
                      );
                    }).toList(),
                  ),
                ],

                if (summary != null && summary.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  _sectionTitle(
                    context,
                    bibliographicLabel('summary', code),
                    family,
                  ),
                  const SizedBox(height: 12),
                  SelectableText(
                    summary,
                    textDirection: direction,
                    textAlign: rtl ? TextAlign.right : TextAlign.left,
                    style: detailTheme.textTheme.bodyLarge?.copyWith(
                      fontFamily: family,
                      height: lineHeight,
                    ),
                  ),
                ],

                const SizedBox(height: 24),
                _sectionTitle(
                  context,
                  _label('readBook'),
                  family,
                ),
                const SizedBox(height: 10),
                _readingOptions(context),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Widget _coverPlaceholder() {
  return Container(
    color: const Color(0xFFE9E4D8),
    alignment: Alignment.center,
    child: const Icon(
      Icons.menu_book_rounded,
      size: 54,
      color: Color(0xFF17324D),
    ),
  );
}
