import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../ocr/domain/models/ocr_page_result.dart';
import '../../../ocr/domain/models/ocr_region.dart';

/// App-owned boundary for cloud/vision OCR (OCR-6).
///
/// Implementations must never log, persist, or expose the image bytes/base64.
abstract interface class VisionOcrService {
  Future<OcrPageResult> recognize({
    required String bookId,
    required int pageNumber,
    required Uint8List imagePng,
    required String providerId,
    required String modelId,
    OcrRegion? region,
    CancelToken? cancelToken,
  });
}
