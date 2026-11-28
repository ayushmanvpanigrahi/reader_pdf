import '../models/ocr_page_result.dart';

abstract interface class IPdfOcrService {
  Future<OcrPageResult> recognizePage({
    required String bookId,
    required String filePath,
    required int pageNumber,
    OcrScript script = OcrScript.latin,
  });

  Future<void> dispose();
}
