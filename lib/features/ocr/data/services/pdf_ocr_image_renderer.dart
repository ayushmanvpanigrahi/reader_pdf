import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:pdfrx/pdfrx.dart';

import '../../domain/models/ocr_region.dart';
import '../../domain/services/ocr_render_size.dart'
    show defaultOcrLongSidePx, resolveOcrRegionRender, resolveOcrRenderSize;

/// Renders a page or selected crop to PNG bytes.
///
/// OCR-6 uses this exact byte array for the consent preview and the request,
/// so the user approves precisely what is sent.
abstract interface class IPdfOcrImageRenderer {
  Future<Uint8List> renderPng({
    required String filePath,
    required int pageNumber,
    OcrRegion? region,
    int longSidePx = defaultOcrLongSidePx,
    int maxFullSidePx = 12000,
    int maxPixels = 3_000_000,
  });
}

class PdfrxOcrImageRenderer implements IPdfOcrImageRenderer {
  const PdfrxOcrImageRenderer();

  @override
  Future<Uint8List> renderPng({
    required String filePath,
    required int pageNumber,
    OcrRegion? region,
    int longSidePx = defaultOcrLongSidePx,
    int maxFullSidePx = 12000,
    int maxPixels = 3_000_000,
  }) async {
    PdfDocument? document;
    PdfImage? pdfImage;
    try {
      document = await PdfDocument.openFile(filePath);
      if (document.pages.isEmpty) {
        throw const FormatException('The PDF has no pages.');
      }
      final index = (pageNumber - 1).clamp(0, document.pages.length - 1);
      final page = await document.pages[index].ensureLoaded();
      final pageSize = ui.Size(page.width, page.height);

      if (region == null) {
        final size = resolveOcrRenderSize(
          pageWidth: pageSize.width,
          pageHeight: pageSize.height,
          longSidePx: longSidePx,
          maxPixels: maxPixels,
        );
        pdfImage = await page.render(
          fullWidth: size.width.roundToDouble(),
          fullHeight: size.height.roundToDouble(),
          backgroundColor: 0xFFFFFFFF,
        );
      } else {
        final crop = _capCropPixels(
          resolveOcrRegionRender(
            pageSize: pageSize,
            region: region.clampedToPages(pageSize),
            longSidePx: longSidePx,
            maxFullSidePx: maxFullSidePx,
          ),
          maxPixels: maxPixels,
        );
        pdfImage = await page.render(
          x: crop.x,
          y: crop.y,
          width: crop.width,
          height: crop.height,
          fullWidth: crop.fullWidth,
          fullHeight: crop.fullHeight,
          backgroundColor: 0xFFFFFFFF,
        );
      }
      if (pdfImage == null) {
        throw const FormatException('Failed to render the PDF page.');
      }
      return await encodeOcrPng(
        pdfImage.pixels,
        pdfImage.width,
        pdfImage.height,
      );
    } finally {
      pdfImage?.dispose();
      await document?.dispose();
    }
  }
}

/// Keeps a region crop within a predictable upload budget while preserving the
/// crop's aspect ratio. Cloud OCR calls this with ~3 MP; ML Kit uses its own
/// 2400 px renderer and does not need the upload cap.
({double fullWidth, double fullHeight, int x, int y, int width, int height})
_capCropPixels(
  ({double fullWidth, double fullHeight, int x, int y, int width, int height})
  crop, {
  required int maxPixels,
}) {
  final pixels = crop.width * crop.height;
  if (maxPixels <= 0 || pixels <= maxPixels) return crop;

  final reduction = math.sqrt(maxPixels / pixels);
  final fullWidth = math.max(1.0, crop.fullWidth * reduction);
  final fullHeight = math.max(1.0, crop.fullHeight * reduction);
  final maxX = fullWidth.round() - 1;
  final maxY = fullHeight.round() - 1;
  final x = (crop.x * reduction).round().clamp(0, maxX);
  final y = (crop.y * reduction).round().clamp(0, maxY);
  final width = math
      .max(1, (crop.width * reduction).round())
      .clamp(1, fullWidth.round() - x);
  final height = math
      .max(1, (crop.height * reduction).round())
      .clamp(1, fullHeight.round() - y);

  return (
    fullWidth: fullWidth,
    fullHeight: fullHeight,
    x: x,
    y: y,
    width: width,
    height: height,
  );
}

/// Converts pdfrx BGRA8888 pixels to PNG without introducing JPEG blur.
Future<Uint8List> encodeOcrPng(
  Uint8List bgraPixels,
  int width,
  int height,
) async {
  final completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    bgraPixels,
    width,
    height,
    ui.PixelFormat.bgra8888,
    completer.complete,
  );
  final image = await completer.future;
  try {
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}
