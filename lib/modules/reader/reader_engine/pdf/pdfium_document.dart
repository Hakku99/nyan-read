import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;
import 'package:pdfrx_engine/pdfrx_engine.dart' as pdfrx;
import 'package:pdfx/pdfx.dart';

import 'pdf_text_source.dart';

/// The file is encrypted and the password is missing or wrong.
class PdfPasswordRequired implements Exception {
  const PdfPasswordRequired();
}

typedef PdfiumOpener = Future<PdfiumDocument?> Function(String path,
    {String? password});

/// Opens [path] with PDFium; null where that is not available. Throws
/// [PdfPasswordRequired] when [password] does not open it.
Future<PdfiumDocument?> openPdfiumDocument(String path,
    {String? password}) async {
  if (!initPdfium()) return null;
  try {
    return PdfiumDocument._(await pdfrx.PdfDocument.openFile(path,
        passwordProvider: pdfrx.createSimplePasswordProvider(password)));
  } on pdfrx.PdfPasswordException {
    throw const PdfPasswordRequired();
  }
}

/// Lets the pdfx viewer show a document pdfx cannot open itself: on phones it
/// takes no password. Drawing goes through PDFium, which is bundled anyway for
/// the text layer, so nothing decrypted is ever written to disk.
class PdfiumDocument extends PdfDocument {
  PdfiumDocument._(this._document)
      : super(
          sourceName: 'pdfium',
          id: 'pdfium-${identityHashCode(_document)}',
          pagesCount: _document.pages.length,
        );

  final pdfrx.PdfDocument _document;

  /// Outline and text of the same open document. Closing it is left to
  /// [close], which owns the document.
  late final PdfTextSource text = PdfiumTextSource(_document, ownsIt: false);

  @override
  Future<PdfPage> getPage(int pageNumber,
          {bool autoCloseAndroid = false}) async =>
      _PdfiumPage(this, _document.pages[pageNumber - 1]);

  @override
  Future<void> close() async {
    if (isClosed) return;
    isClosed = true;
    await _document.dispose();
  }

  @override
  bool operator ==(Object other) => identical(this, other);

  @override
  int get hashCode => identityHashCode(this);
}

class _PdfiumPage extends PdfPage {
  _PdfiumPage(PdfiumDocument document, this._page)
      : super(
          document: document,
          id: '${document.id}-${_page.pageNumber}',
          pageNumber: _page.pageNumber,
          width: _page.width,
          height: _page.height,
          autoCloseAndroid: false,
        );

  final pdfrx.PdfPage _page;

  @override
  Future<PdfPageImage?> render({
    required double width,
    required double height,
    PdfPageImageFormat format = PdfPageImageFormat.jpeg,
    String? backgroundColor,
    Rect? cropRect,
    int quality = 100,
    bool forPrint = false,
    bool removeTempFile = true,
  }) async {
    final image = await _page.render(fullWidth: width, fullHeight: height);
    if (image == null) return null;
    final (int w, int h) = (image.width, image.height);
    final Uint8List jpeg;
    try {
      // JPEG because the viewer keeps every page it has shown: raw pixels
      // would be about 8 MB each.
      jpeg = await compute(_encodeJpeg, (image.pixels, w, h));
    } finally {
      image.dispose();
    }
    return _PdfiumPageImage(
        id: id, pageNumber: pageNumber, width: w, height: h, bytes: jpeg);
  }

  @override
  Future<PdfPageTexture> createTexture() =>
      throw UnsupportedError('Not used by PdfView');

  @override
  Future<void> close() async => isClosed = true; // The document owns it.

  @override
  bool operator ==(Object other) => identical(this, other);

  @override
  int get hashCode => identityHashCode(this);
}

Uint8List _encodeJpeg((Uint8List, int, int) bgra) => img.encodeJpg(
      img.Image.fromBytes(
        width: bgra.$2,
        height: bgra.$3,
        bytes: bgra.$1.buffer,
        bytesOffset: bgra.$1.offsetInBytes,
        numChannels: 4,
        order: img.ChannelOrder.bgra,
      ),
      quality: 90,
    );

class _PdfiumPageImage extends PdfPageImage {
  const _PdfiumPageImage({
    required super.id,
    required super.pageNumber,
    required super.width,
    required super.height,
    required super.bytes,
  }) : super(format: PdfPageImageFormat.jpeg, quality: 90);

  @override
  bool operator ==(Object other) => identical(this, other);

  @override
  int get hashCode => identityHashCode(this);
}
