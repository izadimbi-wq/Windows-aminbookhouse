
import 'package:flutter/services.dart';
import 'package:pdfx/pdfx.dart';

/// Abstraction for where a book's PDF is stored.
abstract class PdfSource {
  const PdfSource();

  Future<PdfDocument> open();
}

/// Opens a PDF bundled inside the application package.
class AssetPdfSource extends PdfSource {
  const AssetPdfSource(this.assetPath);

  final String assetPath;

  @override
  Future<PdfDocument> open() async {
    final data = await rootBundle.load(assetPath);

    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );

    return PdfDocument.openData(bytes);
  }
}

/// Reserved for the future server-backed delivery implementation.
class RemotePdfSource extends PdfSource {
  const RemotePdfSource(this.resourceId);

  final String resourceId;

  @override
  Future<PdfDocument> open() => Future<PdfDocument>.error(
        UnsupportedError(
          'Remote PDF access is not enabled in this application version.',
        ),
      );
}
