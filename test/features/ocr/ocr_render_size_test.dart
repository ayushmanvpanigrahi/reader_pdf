import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_reader/features/ocr/domain/services/ocr_render_size.dart';

void main() {
  test('scales portrait page so the long side is 2400 px', () {
    final size = resolveOcrRenderSize(pageWidth: 1000, pageHeight: 2000);
    expect(size.width, closeTo(1200, 0.01));
    expect(size.height, closeTo(2400, 0.01));
  });

  test('scales landscape page so the long side is 2400 px', () {
    final size = resolveOcrRenderSize(pageWidth: 2000, pageHeight: 1000);
    expect(size.width, closeTo(2400, 0.01));
    expect(size.height, closeTo(1200, 0.01));
  });

  test('caps total pixels for near-square pages', () {
    final size = resolveOcrRenderSize(
      pageWidth: 2000,
      pageHeight: 2000,
      maxPixels: 5_000_000,
    );
    expect(size.width * size.height, lessThanOrEqualTo(5_000_001));
    expect(size.width, lessThan(2400));
  });

  test('falls back to 1x1 for invalid page dimensions', () {
    final size = resolveOcrRenderSize(pageWidth: 0, pageHeight: 0);
    expect(size.width, 1.0);
    expect(size.height, 1.0);
  });
}
