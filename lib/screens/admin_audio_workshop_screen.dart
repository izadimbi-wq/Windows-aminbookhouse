import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/audio_conversion_service.dart';

class AdminAudioWorkshopScreen extends StatefulWidget {
  const AdminAudioWorkshopScreen({super.key});

  @override
  State<AdminAudioWorkshopScreen> createState() =>
      _AdminAudioWorkshopScreenState();
}

class _AdminAudioWorkshopScreenState extends State<AdminAudioWorkshopScreen> {
  final List<PlatformFile> _files = [];
  final TextEditingController _bookIdController = TextEditingController();
  final List<AudioConversionResult> _results = [];
  String _mode = 'quick';
  String _codec = 'mp3';
  String _quickQuality = 'balanced';
  int _bitrate = 96;
  int _sampleRate = 44100;
  int _flacLevel = 8;
  String? _outputDirectory;
  bool _working = false;
  String _status = 'فایل صوتی را انتخاب کنید و سپس تنظیمات تبدیل را انجام دهید.';
  bool _hasError = false;

  static const _codecLabels = <String, String>{
    'mp3': 'MP3 — سازگاری بسیار گسترده',
    'aac': 'AAC / M4A — کیفیت خوب با حجم کمتر',
    'opus': 'Opus — فشرده‌سازی بسیار مؤثر',
    'vorbis': 'OGG Vorbis',
    'flac': 'FLAC — بدون افت کیفیت',
  };

  static const _bitrates = <int>[32, 48, 64, 80, 96, 112, 128, 160, 192, 256, 320];

  int get _effectiveBitrate {
    if (_mode == 'pro') return _bitrate;
    return switch (_quickQuality) {
      'small' => _codec == 'opus' ? 48 : (_codec == 'aac' ? 64 : 96),
      'high' => _codec == 'opus' ? 128 : (_codec == 'aac' ? 160 : 192),
      _ => _codec == 'opus' ? 64 : (_codec == 'aac' ? 96 : 128),
    };
  }

  Future<void> _pickFiles() async {
    try {
      final selection = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: true,
        withData: false,
      );
      if (!mounted || selection == null) return;
      setState(() {
        _files
          ..clear()
          ..addAll(selection.files.where((f) => f.path != null));
        _results.clear();
        _status = '${_files.length} فایل صوتی انتخاب شد.';
        _hasError = _files.isEmpty;
      });
    } catch (error) {
      _showStatus('انتخاب فایل ناموفق بود: $error', error: true);
    }
  }

  Future<void> _pickOutputDirectory() async {
    try {
      final directory = await FilePicker.platform.getDirectoryPath(
        dialogTitle: 'پوشه ذخیره فایل‌های تبدیل‌شده',
      );
      if (!mounted || directory == null) return;
      setState(() {
        _outputDirectory = directory;
        _status = 'پوشه خروجی انتخاب شد.';
        _hasError = false;
      });
    } catch (error) {
      _showStatus('انتخاب پوشه ناموفق بود: $error', error: true);
    }
  }

  Future<void> _convert() async {
    if (_working) return;
    if (_files.isEmpty) {
      _showStatus('ابتدا دست‌کم یک فایل صوتی انتخاب کنید.', error: true);
      return;
    }
    if (_outputDirectory == null) {
      _showStatus('ابتدا پوشه ذخیره خروجی را انتخاب کنید.', error: true);
      return;
    }

    setState(() {
      _working = true;
      _results.clear();
      _status = 'در حال آماده‌سازی موتور تبدیل…';
      _hasError = false;
    });

    try {
      final options = AudioConversionOptions(
        codec: _codec,
        bitrateKbps: _effectiveBitrate,
        sampleRate: _sampleRate,
        flacCompressionLevel: _flacLevel,
      );
      // Check the bundled executable before processing the batch.
      await AudioConversionService.executablePath();

      var completed = 0;
      for (final selected in _files) {
        if (!mounted) return;
        setState(() => _status =
            'در حال تبدیل ${completed + 1} از ${_files.length}: ${selected.name}');
        final result = await AudioConversionService.convert(
          inputPath: selected.path!,
          outputDirectory: _outputDirectory!,
          options: options,
          bookId: _bookIdController.text,
        );
        completed++;
        if (mounted) setState(() => _results.add(result));
      }
      _showStatus('تبدیل ${completed} فایل با موفقیت انجام شد. فایل‌های اصلی دست‌نخورده باقی ماندند.');
    } catch (error) {
      _showStatus('تبدیل کامل نشد: $error', error: true);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _showStatus(String message, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _status = message;
      _hasError = error;
    });
  }

  String _formatSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }

  @override
  void dispose() {
    _bookIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('کارگاه صوتی Aminbookhouse'),
          centerTitle: true,
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: ListView(
              padding: const EdgeInsets.all(22),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.download_for_offline_outlined,
                                color: theme.colorScheme.primary, size: 28),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text('موتور صوتی FFmpeg',
                                  style: theme.textTheme.titleMedium),
                            ),
                            const Chip(label: Text('نصب یک‌باره')),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'برای فعال شدن تبدیل صوت، موتور صوتی را فقط یک‌بار از صفحه انتشار دریافت کنید. این موتور جدا از برنامه است و در به‌روزرسانی‌های بعدی نیازی به دریافت دوباره آن نیست.',
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () => launchUrl(
                            Uri.parse('https://github.com/izadimbi-wq/Windows-aminbookhouse/releases/latest'),
                            mode: LaunchMode.externalApplication,
                          ),
                          icon: const Icon(Icons.open_in_new),
                          label: const Text('دریافت موتور صوتی از GitHub Releases'),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'راهنمای نصب (همراه برنامه در فایل AUDIO_ENGINE_INSTALL_FA.txt نیز موجود است):',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          '۱. فایل Aminbookhouse-Audio-Engine-Windows-x64.zip را از بخش Assets دانلود کنید.\n'
                          '۲. ZIP را باز کنید؛ پوشه AudioEngine را استخراج کنید.\n'
                          '۳. پوشه AudioEngine را کنار فایل aminbookhouse.exe قرار دهید؛ مسیر نهایی باید AudioEngine\\ffmpeg.exe باشد.\n'
                          '۴. برنامه را ببندید و دوباره اجرا کنید.\n'
                          '۵. در کارگاه صوتی یک فایل کوتاه را آزمایشی تبدیل کنید.\n'
                          'نکته: فایل اصلی کتاب حذف یا بازنویسی نمی‌شود.',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.graphic_eq_rounded,
                                size: 32, color: theme.colorScheme.primary),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text('تبدیل و بهینه‌سازی فایل صوتی',
                                  style: theme.textTheme.titleLarge),
                            ),
                            const Chip(
                              avatar: Icon(Icons.offline_bolt, size: 18),
                              label: Text('آفلاین'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'تبدیل روی همین رایانه انجام می‌شود. موتور FFmpeg جداگانه دریافت می‌شود و پس از یک‌بار استخراج در کنار برنامه، به نصب مجدد نیاز ندارد. فایل اصلی حذف یا بازنویسی نمی‌شود.',
                        ),
                        const SizedBox(height: 18),
                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(
                              value: 'quick',
                              icon: Icon(Icons.bolt_rounded),
                              label: Text('حالت سریع'),
                            ),
                            ButtonSegment(
                              value: 'pro',
                              icon: Icon(Icons.tune_rounded),
                              label: Text('حالت حرفه‌ای'),
                            ),
                          ],
                          selected: {_mode},
                          onSelectionChanged: _working
                              ? null
                              : (value) => setState(() => _mode = value.first),
                        ),
                        const SizedBox(height: 18),
                        OutlinedButton.icon(
                          onPressed: _working ? null : _pickFiles,
                          icon: const Icon(Icons.library_music_outlined),
                          label: Text(_files.isEmpty
                              ? 'انتخاب فایل صوتی (تکی یا گروهی)'
                              : 'تغییر فایل‌ها — ${_files.length} انتخاب‌شده'),
                        ),
                        if (_files.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            constraints: const BoxConstraints(maxHeight: 150),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: ListView.builder(
                              shrinkWrap: true,
                              itemCount: _files.length,
                              itemBuilder: (_, index) => Padding(
                                padding: const EdgeInsets.symmetric(vertical: 3),
                                child: Row(
                                  children: [
                                    const Icon(Icons.audio_file_outlined, size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(_files[index].name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis),
                                    ),
                                    Text(_formatSize(_files[index].size),
                                        style: theme.textTheme.bodySmall),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: _codec,
                          decoration: const InputDecoration(
                            labelText: 'قالب خروجی / کُدک',
                            border: OutlineInputBorder(),
                          ),
                          items: _codecLabels.entries
                              .map((e) => DropdownMenuItem(
                                  value: e.key, child: Text(e.value)))
                              .toList(),
                          onChanged: _working
                              ? null
                              : (value) => setState(() {
                                    if (value != null) _codec = value;
                                  }),
                        ),
                        const SizedBox(height: 14),
                        if (_mode == 'quick') ...[
                          DropdownButtonFormField<String>(
                            value: _quickQuality,
                            decoration: const InputDecoration(
                              labelText: 'کیفیت آماده',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(
                                  value: 'small',
                                  child: Text('کم‌حجم — مناسب گفتار و کتاب صوتی')),
                              DropdownMenuItem(
                                  value: 'balanced',
                                  child: Text('متعادل — پیشنهاد کارگاه')),
                              DropdownMenuItem(
                                  value: 'high',
                                  child: Text('کیفیت بالا — حجم بیشتر')),
                            ],
                            onChanged: _working
                                ? null
                                : (value) => setState(() {
                                      if (value != null) _quickQuality = value;
                                    }),
                          ),
                          const SizedBox(height: 8),
                          if (_codec != 'flac')
                            Text(
                              'نرخ بیت انتخاب‌شده: $_effectiveBitrate kbps',
                              style: theme.textTheme.bodyMedium,
                            )
                          else
                            const Text('FLAC بدون افت است؛ نرخ بیت ثابت ندارد.'),
                        ] else ...[
                          DropdownButtonFormField<int>(
                            value: _bitrate,
                            decoration: const InputDecoration(
                              labelText: 'Bitrate (kbps) — برای FLAC کاربرد ندارد',
                              border: OutlineInputBorder(),
                            ),
                            items: _bitrates
                                .map((v) => DropdownMenuItem(
                                    value: v, child: Text('$v kbps')))
                                .toList(),
                            onChanged: _working
                                ? null
                                : (value) => setState(() {
                                      if (value != null) _bitrate = value;
                                    }),
                          ),
                          if (_codec != 'flac') ...[
                            const SizedBox(height: 14),
                            DropdownButtonFormField<int>(
                              value: _sampleRate,
                              decoration: const InputDecoration(
                                labelText: 'Sample Rate',
                                border: OutlineInputBorder(),
                              ),
                              items: const [22050, 32000, 44100, 48000]
                                  .map((v) => DropdownMenuItem(
                                      value: v, child: Text('$v Hz')))
                                  .toList(),
                              onChanged: _working
                                  ? null
                                  : (value) => setState(() {
                                        if (value != null) _sampleRate = value;
                                      }),
                            ),
                          ],
                          if (_codec == 'flac') ...[
                            const SizedBox(height: 14),
                            DropdownButtonFormField<int>(
                              value: _flacLevel,
                              decoration: const InputDecoration(
                                labelText: 'FLAC compression level (0–12)',
                                border: OutlineInputBorder(),
                              ),
                              items: List.generate(13, (i) => i)
                                  .map((v) => DropdownMenuItem(
                                      value: v, child: Text('$v')))
                                  .toList(),
                              onChanged: _working
                                  ? null
                                  : (value) => setState(() {
                                        if (value != null) _flacLevel = value;
                                      }),
                            ),
                          ],
                        ],
                        const SizedBox(height: 16),
                        TextField(
                          controller: _bookIdController,
                          enabled: !_working,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'BookID (اختیاری)',
                            hintText: 'مثلاً UR0001',
                            helperText: 'در صورت ورود، BookID به ابتدای نام فایل خروجی افزوده می‌شود.',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: _working ? null : _pickOutputDirectory,
                          icon: const Icon(Icons.folder_open_rounded),
                          label: Text(_outputDirectory == null
                              ? 'انتخاب پوشه ذخیره خروجی'
                              : 'پوشه خروجی: $_outputDirectory'),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _working ? null : _convert,
                          icon: _working
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.compress_rounded),
                          label: Text(_working ? 'در حال تبدیل…' : 'شروع تبدیل'),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: _hasError
                                ? theme.colorScheme.errorContainer
                                : theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(_hasError
                                  ? Icons.error_outline
                                  : Icons.info_outline),
                              const SizedBox(width: 9),
                              Expanded(child: Text(_status)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_results.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text('گزارش تبدیل', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  ..._results.map((result) {
                    final saved = result.inputBytes - result.outputBytes;
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          saved >= 0 ? Icons.trending_down : Icons.info_outline,
                          color: saved >= 0
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                        title: Text(
                          File(result.outputPath).uri.pathSegments.last,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${_formatSize(result.inputBytes)} ← ${_formatSize(result.outputBytes)}  •  '
                          '${saved >= 0 ? 'کاهش' : 'افزایش'} حجم: ${result.savedPercent.abs().toStringAsFixed(1)}٪',
                        ),
                      ),
                    );
                  }),
                ],
                const SizedBox(height: 12),
                Text(
                  'برای اضافه شدن فایل‌های خروجی به مخزن کتابخانه، پوشه assets/Attachments/AUDIOBOOK را به‌عنوان مقصد انتخاب کنید و BookID را وارد کنید. خروجی FLAC بدون افت کیفیت است و الزاماً حجم را کاهش نمی‌دهد؛ نتیجه واقعی به نوع فایل و کُدک بستگی دارد.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
