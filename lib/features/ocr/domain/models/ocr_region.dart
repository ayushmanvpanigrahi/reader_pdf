import 'dart:ui';

import 'package:equatable/equatable.dart';

/// A user-selected rectangle for OCR.
///
/// Coordinates are in **rotated PDF page points with a top-left origin**, the
/// same space used by `PdfPage.render({x, y, width, height})`. This keeps the
/// region independent of viewer zoom and page layout. See guide §6.
class OcrRegion extends Equatable {
  const OcrRegion({required this.rect});

  final Rect rect;

  double get width => rect.width;
  double get height => rect.height;

  /// Rejects tiny accidental drags before paying for an OCR run.
  bool get isValid => width >= 8 && height >= 8;

  /// Stable identity for the cache key. One decimal place in points is enough
  /// (~0.35 mm at 72 dpi) and avoids float jitter from gesture conversions.
  String get cacheKey =>
      '${rect.left.toStringAsFixed(1)},${rect.top.toStringAsFixed(1)},'
      '${width.toStringAsFixed(1)},${height.toStringAsFixed(1)}';

  OcrRegion clampedToPages(Size pageSize) {
    return OcrRegion(
      rect: rect.intersect(
        Rect.fromLTWH(0, 0, pageSize.width, pageSize.height),
      ),
    );
  }

  @override
  List<Object?> get props => [rect];
}
