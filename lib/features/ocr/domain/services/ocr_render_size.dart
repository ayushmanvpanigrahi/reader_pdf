import 'dart:math' as math;
import 'dart:ui';

import '../models/ocr_region.dart';

/// Shared starting resolution for OCR rendering. Tune on real scans only.
const int defaultOcrLongSidePx = 2400;

/// Resolves proportional OCR render dimensions for a PDF page.
///
/// The long side targets [longSidePx] (2400 by default) and total pixels are
/// capped by [maxPixels] to avoid excessive memory use on tall pages.
({double width, double height}) resolveOcrRenderSize({
  required double pageWidth,
  required double pageHeight,
  int longSidePx = 2400,
  int maxPixels = 5_000_000,
}) {
  if (pageWidth <= 0 || pageHeight <= 0 || longSidePx <= 0) {
    return (width: 1.0, height: 1.0);
  }

  var scale = longSidePx / math.max(pageWidth, pageHeight);
  var width = pageWidth * scale;
  var height = pageHeight * scale;

  final pixels = width * height;
  if (pixels > maxPixels && maxPixels > 0) {
    final reduction = math.sqrt(maxPixels / pixels);
    scale *= reduction;
    width *= reduction;
    height *= reduction;
  }

  return (
    width: width.clamp(1.0, longSidePx.toDouble()),
    height: height.clamp(1.0, longSidePx.toDouble()),
  );
}

/// Pixel geometry for rendering only [region] at OCR resolution.
///
/// `fullWidth`/`fullHeight` describe the virtual full page so pdfrx can place
/// the crop; `x`/`y`/`width`/`height` are the cropped sub-area in that same
/// pixel space. The crop's long side targets [longSidePx], which is the point
/// of region OCR: a verse occupies few page points but still gets enough
/// pixels for Devanagari marks. `maxFullSidePx` prevents absurd virtual page
/// sizes when a very small region is selected on a large page.
({double fullWidth, double fullHeight, int x, int y, int width, int height})
resolveOcrRegionRender({
  required Size pageSize,
  required OcrRegion region,
  int longSidePx = 2400,
  int maxFullSidePx = 12000,
}) {
  if (pageSize.width <= 0 ||
      pageSize.height <= 0 ||
      longSidePx <= 0 ||
      !region.isValid) {
    return (fullWidth: 1.0, fullHeight: 1.0, x: 0, y: 0, width: 1, height: 1);
  }

  var scale = longSidePx / math.max(region.width, region.height);
  scale = math.min(scale, maxFullSidePx / pageSize.width);
  scale = math.min(scale, maxFullSidePx / pageSize.height);

  final fullWidth = math.max(1.0, pageSize.width * scale);
  final fullHeight = math.max(1.0, pageSize.height * scale);
  final maxX = fullWidth.round() - 1;
  final maxY = fullHeight.round() - 1;

  final x = (region.rect.left * scale).round().clamp(0, maxX);
  final y = (region.rect.top * scale).round().clamp(0, maxY);
  final width = math
      .max(1, (region.width * scale).round())
      .clamp(1, fullWidth.round() - x);
  final height = math
      .max(1, (region.height * scale).round())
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
