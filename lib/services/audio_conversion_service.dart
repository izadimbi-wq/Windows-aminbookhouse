import 'dart:io';

class AudioConversionOptions {
  const AudioConversionOptions({
    required this.codec,
    required this.bitrateKbps,
    required this.sampleRate,
    this.flacCompressionLevel = 8,
  });

  final String codec;
  final int bitrateKbps;
  final int sampleRate;
  final int flacCompressionLevel;

  String get extension => switch (codec) {
        'aac' => 'm4a',
        'opus' => 'opus',
        'vorbis' => 'ogg',
        'flac' => 'flac',
        _ => 'mp3',
      };

  String get encoder => switch (codec) {
        'aac' => 'aac',
        'opus' => 'libopus',
        'vorbis' => 'libvorbis',
        'flac' => 'flac',
        _ => 'libmp3lame',
      };
}

class AudioConversionResult {
  const AudioConversionResult({
    required this.inputPath,
    required this.outputPath,
    required this.inputBytes,
    required this.outputBytes,
  });

  final String inputPath;
  final String outputPath;
  final int inputBytes;
  final int outputBytes;

  double get savedPercent => inputBytes <= 0
      ? 0
      : ((inputBytes - outputBytes) / inputBytes) * 100;
}

class AudioConversionService {
  static Future<String> executablePath() async {
    if (!Platform.isWindows) {
      throw const ProcessException(
        'ffmpeg',
        [],
        'کارگاه صوتی در حال حاضر فقط در نسخه ویندوز فعال است.',
      );
    }
    final appDirectory = File(Platform.resolvedExecutable).parent;
    final separateEngine = File('${appDirectory.path}\\AudioEngine\\ffmpeg.exe');
    final legacyBundled = File('${appDirectory.path}\\ffmpeg\\ffmpeg.exe');
    final bundled = await separateEngine.exists() ? separateEngine : legacyBundled;
    if (!await bundled.exists()) {
      throw const ProcessException(
        'ffmpeg',
        [],
        'موتور صوتی پیدا نشد. فایل Aminbookhouse-Audio-Engine-Windows-x64.zip را دریافت و در کنار Aminbookhouse.exe استخراج کنید تا پوشه AudioEngine ساخته شود.',
      );
    }
    return bundled.path;
  }

  static Future<AudioConversionResult> convert({
    required String inputPath,
    required String outputDirectory,
    required AudioConversionOptions options,
    String? bookId,
  }) async {
    final ffmpeg = await executablePath();
    final input = File(inputPath);
    if (!await input.exists()) {
      throw FileSystemException('فایل ورودی پیدا نشد.', inputPath);
    }

    final baseName = input.uri.pathSegments.last.replaceFirst(
      RegExp(r'\.[^.]+$'),
      '',
    );
    final normalizedBookId = (bookId ?? '')
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '')
        .toUpperCase();
    final outputBaseName = normalizedBookId.isEmpty ||
            baseName.toUpperCase().startsWith(normalizedBookId.toUpperCase())
        ? baseName
        : '$normalizedBookId-$baseName';
    var output = File(
      '$outputDirectory\\$outputBaseName.${options.extension}',
    );
    var suffix = 1;
    while (await output.exists()) {
      output = File(
        '$outputDirectory\\$outputBaseName-converted-$suffix.${options.extension}',
      );
      suffix++;
    }

    final args = <String>[
      '-hide_banner',
      '-loglevel',
      'error',
      '-y',
      '-i',
      inputPath,
      '-map',
      '0:a:0',
      '-vn',
      '-map_metadata',
      '0',
      '-c:a',
      options.encoder,
    ];

    if (options.codec == 'flac') {
      args.addAll(['-compression_level', '${options.flacCompressionLevel}']);
    } else {
      args.addAll(['-b:a', '${options.bitrateKbps}k']);
    }
    if (options.codec != 'flac') {
      args.addAll(['-ar', '${options.sampleRate}']);
    }
    args.add(output.path);

    final process = await Process.run(ffmpeg, args, runInShell: false);
    if (process.exitCode != 0 || !await output.exists()) {
      final details = (process.stderr ?? '').toString().trim();
      if (await output.exists()) await output.delete();
      throw ProcessException(
        ffmpeg,
        args,
        details.isEmpty
            ? 'تبدیل فایل صوتی انجام نشد.'
            : details.split('\n').take(4).join('\n'),
        process.exitCode,
      );
    }

    return AudioConversionResult(
      inputPath: inputPath,
      outputPath: output.path,
      inputBytes: await input.length(),
      outputBytes: await output.length(),
    );
  }
}
