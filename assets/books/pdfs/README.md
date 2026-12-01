# Bundled book PDFs

Place each approved sample PDF in this directory. Use a stable filename, for example `edition-id.pdf`.

Then set the matching record's `pdfAssetPath` in `assets/data/catalog_seed.json` to the exact asset path, such as `assets/books/pdfs/edition-id.pdf`. Keep `pdfRemoteId` empty for bundled files.

The app opens these files through the in-app `pdfx` reader. The reader exposes no download, save, share, or export controls. Bundling a PDF in an APK cannot guarantee that a technically determined user will be unable to extract the underlying asset; the app UI itself remains read-only.
