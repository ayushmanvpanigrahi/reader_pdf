import '../models/ocr_capabilities.dart';
import '../models/ocr_page_result.dart';
import '../models/ocr_region.dart';

abstract interface class IPdfOcrService {
  Future<OcrPageResult> recognizePage({
    required String bookId,
    required String filePath,
    required int pageNumber,
    OcrScript script = OcrScript.latin,
    OcrScriptMode? mode,
  });

  /// Recognizes a user-selected rectangle only (OCR-5).
  ///
  /// [region] is in rotated page points with a top-left origin. A tiny or
  /// invalid region fails without invoking a recognizer.
  Future<OcrPageResult> recognizeRegion({
    required String bookId,
    required String filePath,
    required int pageNumber,
    required OcrRegion region,
    OcrScript script = OcrScript.latin,
    OcrScriptMode? mode,
  });

  /// Clears cached OCR results, optionally for a single book.
  Future<void> clearCache({String? bookId});

  Future<void> dispose();
}
