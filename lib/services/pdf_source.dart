
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pdfx/pdfx.dart';
import 'package:path/path.dart' as p;

/// Abstraction for where a book's PDF is stored.
abstract class PdfSource {
  const PdfSource();

  Future<PdfDocument> open();
}

/// Opens a PDF bundled inside the application package.
class AssetPdfSource extends PdfSource {
  const AssetPdfSource(this.assetPath);

  final String assetPath;

  String _normalize(String value) {
    return value
        .replaceAll('\\', '/')
        .replaceFirst(RegExp(r'^(\./|/)+'), '')
        .toLowerCase();
  }

  Future<String> _resolveAssetPath() async {
    final requestedPath = assetPath.trim();

    if (requestedPath.isEmpty) {
      throw const FormatException(
        'The PDF asset path is empty.',
      );
    }

    final manifest =
        await AssetManifest.loadFromAssetBundle(rootBundle);

    final assets = manifest.listAssets();

    final normalizedRequested = _normalize(requestedPath);

    // 1. Try exact path, ignoring case differences.
    for (final candidate in assets) {
      if (_normalize(candidate) == normalizedRequested) {
        return candidate;
      }
    }

    // 2. Try matching by filename inside attachment folders.
    final requestedName =
        p.basename(normalizedRequested);

    final matches = assets.where((candidate) {
      return p.basename(_normalize(candidate)) ==
          requestedName;
    }).toList();

    if (matches.length == 1) {
      return matches.first;
    }

    if (matches.length > 1) {
      throw FlutterError(
        'Multiple PDF files have the same filename: '
        '$requestedName\n'
        'Please ensure the attachment path identifies '
        'the correct file.',
      );
    }

    throw FlutterError(
      'PDF asset not found: $requestedPath\n'
      'The file was not found in the application asset manifest.',
    );
  }

  @override
  Future<PdfDocument> open() async {
    final resolvedPath = await _resolveAssetPath();

    final data = await rootBundle.load(resolvedPath);

    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );

    if (bytes.length < 5 ||
        bytes[0] != 0x25 ||
        bytes[1] != 0x50 ||
        bytes[2] != 0x44 ||
        bytes[3] != 0x46 ||
        bytes[4] != 0x2D) {
      throw FormatException(
        'Invalid PDF file: $resolvedPath',
      );
    }

    return PdfDocument.openData(bytes);
  }
}

/// Reserved for future server-backed delivery.
class RemotePdfSource extends PdfSource {
  const RemotePdfSource(this.resourceId);

  final String resourceId;

  @override
  Future<PdfDocument> open() {
    return Future<PdfDocument>.error(
      UnsupportedError(
        'Remote PDF access is not enabled '
        'in this application version.',
      ),
    );
  }
}
