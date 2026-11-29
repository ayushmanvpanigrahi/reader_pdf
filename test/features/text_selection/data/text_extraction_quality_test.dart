import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_capabilities.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_page_result.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_region.dart';
import 'package:pdf_reader/features/ocr/domain/services/pdf_ocr_service.dart';
import 'package:pdf_reader/features/text_selection/data/services/text_extraction_service_impl.dart';
import 'package:pdf_reader/features/text_selection/domain/native_text_quality.dart';

class _FakeOcrService implements IPdfOcrService {
  var calls = 0;
  var regionCalls = 0;
  OcrRegion? lastRegion;

  @override
  Future<OcrPageResult> recognizePage({
    required String bookId,
    required String filePath,
    required int pageNumber,
    OcrScript script = OcrScript.latin,
    OcrScriptMode? mode,
  }) async {
    calls++;
    return OcrPageResult(
      bookId: bookId,
      pageNumber: pageNumber,
      text: 'भूमिरापोऽनलो वायुः\nBhagavad Gita 7.4',
      blocks: const <OcrBlock>[
        OcrBlock(
          text: 'भूमिरापोऽनलो वायुः',
          lines: <String>['भूमिरापोऽनलो वायुः'],
        ),
        OcrBlock(
          text: 'Bhagavad Gita 7.4',
          lines: <String>['Bhagavad Gita 7.4'],
        ),
      ],
      mode: mode ?? OcrScriptMode.latin,
      detectedLanguages: const <String>{'hi'},
      source: OcrSource.ocr,
      status: OcrStatus.success,
    );
  }

  @override
  Future<OcrPageResult> recognizeRegion({
    required String bookId,
    required String filePath,
    required int pageNumber,
    required OcrRegion region,
    OcrScript script = OcrScript.latin,
    OcrScriptMode? mode,
  }) async {
    regionCalls++;
    lastRegion = region;
    return OcrPageResult(
      bookId: bookId,
      pageNumber: pageNumber,
      text: 'भूमिरापोऽनलो वायुः',
      blocks: const <OcrBlock>[],
      mode: mode ?? OcrScriptMode.latin,
      source: OcrSource.ocr,
      status: OcrStatus.success,
      region: region,
      notes: const <String>['Cropped OCR from the selected area.'],
    );
  }

  @override
  Future<void> clearCache({String? bookId}) async {}

  @override
  Future<void> dispose() async {}
}

void main() {
  const missingPdf = 'does-not-exist-quality-gate.pdf';

  test(
    'routes private-use selection garbage to OCR and explains why',
    () async {
      final ocr = _FakeOcrService();
      final service = TextExtractionServiceImpl(ocrService: ocr);

      final passage = await service.extractFromSelection(
        bookId: 'b1',
        filePath: missingPdf,
        pageNumber: 7,
        rawSelectedText: '\uE001\uE002\uE003\uE004\uE005\uE006',
      );

      expect(ocr.calls, 1);
      expect(passage.isOcr, isTrue);
      expect(passage.selectedText, contains('भूमिरापोऽनलो वायुः'));
      expect(passage.selectedText, contains('Bhagavad Gita 7.4'));
      expect(passage.notes.any((note) => note.contains('Private-use')), isTrue);
    },
  );

  test(
    'keeps a clean selection but suggests OCR when the page layer is empty',
    () async {
      final ocr = _FakeOcrService();
      final service = TextExtractionServiceImpl(ocrService: ocr);

      final passage = await service.extractFromSelection(
        bookId: 'b1',
        filePath: missingPdf,
        pageNumber: 7,
        rawSelectedText: 'A clean English selection.',
      );

      expect(ocr.calls, 0);
      expect(passage.isOcr, isFalse);
      expect(passage.selectedText, 'A clean English selection.');
      expect(passage.surroundingContext, isNull);
      expect(
        passage.notes.any((note) => note.contains('no readable text layer')),
        isTrue,
      );
    },
  );

  test(
    'extractFromRegion passes the crop through and labels the passage',
    () async {
      final ocr = _FakeOcrService();
      final service = TextExtractionServiceImpl(ocrService: ocr);
      const region = OcrRegion(rect: Rect.fromLTWH(10, 20, 300, 120));

      final passage = await service.extractFromRegion(
        bookId: 'b1',
        filePath: missingPdf,
        pageNumber: 7,
        region: region,
      );

      expect(ocr.regionCalls, 1);
      expect(ocr.lastRegion, region);
      expect(ocr.calls, 0);
      expect(passage.isOcr, isTrue);
      expect(passage.region, region);
      expect(passage.selectedText, contains('भूमिरापोऽनलो वायुः'));
      expect(
        passage.notes.any((note) => note.contains('selected area')),
        isTrue,
      );
    },
  );

  test('assessPageText reports empty for a missing file', () async {
    final service = TextExtractionServiceImpl(ocrService: _FakeOcrService());
    final assessment = await service.assessPageText(
      filePath: missingPdf,
      pageNumber: 1,
    );
    expect(assessment.quality, TextQuality.empty);
    expect(assessment.shouldOfferOcr, isTrue);
  });
}
