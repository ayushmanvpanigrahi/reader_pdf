import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_capabilities.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_region.dart';
import 'package:pdf_reader/features/ocr/domain/services/ocr_render_size.dart';
import 'package:pdf_reader/features/ocr/domain/services/ocr_result_cache.dart';

void main() {
  group('OcrRegion', () {
    test('reports validity and a stable cache key', () {
      const region = OcrRegion(rect: Rect.fromLTWH(10.04, 20.06, 300, 120));
      expect(region.isValid, isTrue);
      expect(region.cacheKey, '10.0,20.1,300.0,120.0');

      const tiny = OcrRegion(rect: Rect.fromLTWH(0, 0, 4, 4));
      expect(tiny.isValid, isFalse);
    });

    test('clamps to page bounds', () {
      const region = OcrRegion(rect: Rect.fromLTWH(900, 1300, 400, 300));
      final clamped = region.clampedToPages(const Size(1000, 1400));
      expect(clamped.rect, Rect.fromLTWH(900, 1300, 100, 100));
    });
  });

  group('resolveOcrRegionRender', () {
    test('scales the crop long side while keeping the full-page grid', () {
      final render = resolveOcrRegionRender(
        pageSize: const Size(1000, 1400),
        region: const OcrRegion(rect: Rect.fromLTWH(100, 200, 400, 300)),
      );

      expect(render.fullWidth, 6000);
      expect(render.fullHeight, 8400);
      expect(render.x, 600);
      expect(render.y, 1200);
      expect(render.width, 2400);
      expect(render.height, 1800);
    });

    test('caps virtual page size for tiny crops on large pages', () {
      final render = resolveOcrRegionRender(
        pageSize: const Size(4000, 6000),
        region: const OcrRegion(rect: Rect.fromLTWH(100, 200, 200, 150)),
      );

      expect(render.fullWidth, 8000);
      expect(render.fullHeight, 12000);
      expect(render.x, 200);
      expect(render.y, 400);
      expect(render.width, 400);
      expect(render.height, 300);
    });

    test('rejects invalid regions', () {
      final render = resolveOcrRegionRender(
        pageSize: const Size(1000, 1400),
        region: const OcrRegion(rect: Rect.fromLTWH(0, 0, 1, 1)),
      );
      expect(render.width, 1);
      expect(render.height, 1);
    });
  });

  group('OcrCacheKey', () {
    test('treats different crops on one page as separate entries', () {
      OcrCacheKey key(OcrRegion? region) => OcrCacheKey(
        bookId: 'b1',
        filePath: 'a.pdf',
        pageNumber: 3,
        mode: OcrScriptMode.auto,
        engineVersion: 'v1',
        region: region,
      );

      const a = OcrRegion(rect: Rect.fromLTWH(0, 0, 100, 100));
      const b = OcrRegion(rect: Rect.fromLTWH(10, 0, 100, 100));
      expect(key(a), key(a));
      expect(key(a), isNot(key(b)));
      expect(key(a), isNot(key(null)));
      expect(key(null).toString(), contains('region=page'));
    });
  });
}
