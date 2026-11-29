import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_capabilities.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_page_result.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_region.dart';
import 'package:pdf_reader/features/text_selection/domain/models/extracted_text_passage.dart';
import 'package:pdf_reader/features/text_selection/domain/models/native_text_assessment.dart';

abstract interface class ITextExtractionService {
  Future<ExtractedTextPassage> extractFromSelection({
    required String bookId,
    required String filePath,
    required int pageNumber,
    required String rawSelectedText,
  });

  Future<ExtractedTextPassage> extractViaOcr({
    required String bookId,
    required String filePath,
    required int pageNumber,
    OcrScript script = OcrScript.latin,
    OcrScriptMode? mode,
  });

  /// Runs OCR on a user-selected page area (OCR-5).
  Future<ExtractedTextPassage> extractFromRegion({
    required String bookId,
    required String filePath,
    required int pageNumber,
    required OcrRegion region,
    OcrScript script = OcrScript.latin,
    OcrScriptMode? mode,
  });

  /// Runs opt-in cloud OCR on a prepared PNG (OCR-6).
  ///
  /// Consent and rendering happen in the UI; this service only maps the
  /// provider result into a passage and never handles an API key.
  Future<ExtractedTextPassage> extractViaEnhancedOcr({
    required String bookId,
    required int pageNumber,
    required Uint8List imagePng,
    required String providerId,
    required String modelId,
    OcrRegion? region,
    CancelToken? cancelToken,
  });

  /// Loads and assesses the native text layer of one page (OCR-4).
  ///
  /// Callers use [NativeTextAssessment.shouldOfferOcr] to decide whether to
  /// suggest or run OCR instead of trusting the PDF text layer.
  Future<NativeTextAssessment> assessPageText({
    required String filePath,
    required int pageNumber,
  });

  String? extractSurroundingContext({
    required String fullPageText,
    required String selectedText,
    int maxContextChars = 350,
  });
}
