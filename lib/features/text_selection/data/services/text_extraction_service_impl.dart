import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:pdf_reader/core/utils/app_logger.dart';
import 'package:pdf_reader/features/ai/domain/services/vision_ocr_service.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_capabilities.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_page_result.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_region.dart';
import 'package:pdf_reader/features/ocr/domain/services/pdf_ocr_service.dart';
import 'package:pdf_reader/features/text_selection/domain/models/extracted_text_passage.dart';
import 'package:pdf_reader/features/text_selection/domain/models/native_text_assessment.dart';
import 'package:pdf_reader/features/text_selection/domain/native_text_quality.dart';
import 'package:pdf_reader/features/text_selection/domain/services/text_extraction_service.dart';

class TextExtractionServiceImpl implements ITextExtractionService {
  static const int maxContextChars = 20000;
  final IPdfOcrService ocrService;

  /// Null when cloud OCR is unavailable (e.g. web or before OCR-6 setup).
  final VisionOcrService? visionOcrService;

  TextExtractionServiceImpl({required this.ocrService, this.visionOcrService});

  String _capContext(String text) {
    final trimmed = text.trim();
    if (trimmed.length <= maxContextChars) return trimmed;
    return '${trimmed.substring(0, maxContextChars)}… (truncated)';
  }

  @override
  Future<ExtractedTextPassage> extractFromSelection({
    required String bookId,
    required String filePath,
    required int pageNumber,
    required String rawSelectedText,
  }) async {
    final cleanSelection = _normalizeWhitespace(rawSelectedText);
    final selectionQuality = assessNativeText(cleanSelection);

    final assessment = await assessPageText(
      filePath: filePath,
      pageNumber: pageNumber,
    );

    // Only use native page text as context when the layer is trustworthy.
    final context =
        assessment.quality == TextQuality.ok &&
            assessment.text.trim().isNotEmpty
        ? _capContext(assessment.text)
        : null;

    // A broken selection (PUA glyphs, replacement chars, matra-first words)
    // must never be trusted. Route to OCR and tell the user why.
    if (selectionQuality.quality != TextQuality.ok) {
      final reason = selectionQuality.reason ?? 'No text layer';
      AppLogger.info(
        '[TextExtractionService] Selection text layer unreliable '
        '($reason), routing to OCR',
      );
      final ocrPassage = await extractViaOcr(
        bookId: bookId,
        filePath: filePath,
        pageNumber: pageNumber,
      );
      return ocrPassage.copyWith(
        notes: <String>[
          'The selected text looks unreliable ($reason). Used OCR instead.',
          ...ocrPassage.notes,
        ],
      );
    }

    final notes = <String>[];
    if (assessment.shouldOfferOcr) {
      final suggestion = assessment.ocrSuggestion;
      if (suggestion != null) notes.add(suggestion);
    }

    return ExtractedTextPassage(
      selectedText: cleanSelection,
      surroundingContext: context,
      pageNumber: pageNumber,
      bookId: bookId,
      isOcr: false,
      isUncertain: false,
      notes: notes,
    );
  }

  @override
  Future<NativeTextAssessment> assessPageText({
    required String filePath,
    required int pageNumber,
  }) async {
    final empty = const NativeTextAssessment(
      quality: TextQuality.empty,
      reason: 'No text layer',
      text: '',
    );
    if (!File(filePath).existsSync()) return empty;

    PdfDocument? document;
    try {
      document = await PdfDocument.openFile(filePath);
      if (document.pages.isEmpty) return empty;

      final pageIndex = (pageNumber - 1).clamp(0, document.pages.length - 1);
      final page = await document.pages[pageIndex].ensureLoaded();
      final rawText = await page.loadText();
      final fullText = (rawText?.fullText ?? '').trim();
      final assessment = assessNativeText(fullText);
      return NativeTextAssessment(
        quality: assessment.quality,
        reason: assessment.reason,
        text: fullText,
      );
    } catch (e) {
      AppLogger.warning(
        '[TextExtractionService] Failed to assess native page text: $e',
      );
      return empty;
    } finally {
      await document?.dispose();
    }
  }

  @override
  Future<ExtractedTextPassage> extractViaOcr({
    required String bookId,
    required String filePath,
    required int pageNumber,
    OcrScript script = OcrScript.latin,
    OcrScriptMode? mode,
  }) async {
    AppLogger.info(
      '[TextExtractionService] Running OCR for book=$bookId page=$pageNumber',
    );
    final ocrResult = await ocrService.recognizePage(
      bookId: bookId,
      filePath: filePath,
      pageNumber: pageNumber,
      script: script,
      mode: mode,
    );
    return _passageFromOcrResult(ocrResult);
  }

  @override
  Future<ExtractedTextPassage> extractFromRegion({
    required String bookId,
    required String filePath,
    required int pageNumber,
    required OcrRegion region,
    OcrScript script = OcrScript.latin,
    OcrScriptMode? mode,
  }) async {
    AppLogger.info(
      '[TextExtractionService] Running area OCR for book=$bookId '
      'page=$pageNumber',
    );
    final ocrResult = await ocrService.recognizeRegion(
      bookId: bookId,
      filePath: filePath,
      pageNumber: pageNumber,
      region: region,
      script: script,
      mode: mode,
    );
    return _passageFromOcrResult(ocrResult);
  }

  @override
  Future<ExtractedTextPassage> extractViaEnhancedOcr({
    required String bookId,
    required int pageNumber,
    required Uint8List imagePng,
    required String providerId,
    required String modelId,
    OcrRegion? region,
    CancelToken? cancelToken,
  }) async {
    AppLogger.info(
      '[TextExtractionService] Running enhanced OCR for book=$bookId '
      'page=$pageNumber provider=$providerId',
    );
    final vision = visionOcrService;
    if (vision == null) {
      return ExtractedTextPassage(
        selectedText: '',
        pageNumber: pageNumber,
        bookId: bookId,
        isOcr: true,
        isUncertain: true,
        isUnsupported: true,
        ocrMode: OcrScriptMode.enhancedCloud,
        notes: const <String>['Enhanced OCR is not configured.'],
        failureMessage: 'Enhanced OCR is not configured.',
        region: region,
        providerId: providerId,
        modelId: modelId,
      );
    }
    final result = await vision.recognize(
      bookId: bookId,
      pageNumber: pageNumber,
      imagePng: imagePng,
      providerId: providerId,
      modelId: modelId,
      region: region,
      cancelToken: cancelToken,
    );
    return _passageFromOcrResult(result);
  }

  ExtractedTextPassage _passageFromOcrResult(OcrPageResult ocrResult) {
    if (ocrResult.status == OcrStatus.unsupported) {
      return ExtractedTextPassage(
        selectedText: '',
        pageNumber: ocrResult.pageNumber,
        bookId: ocrResult.bookId,
        isOcr: true,
        isUncertain: true,
        isUnsupported: true,
        ocrMode: ocrResult.mode,
        detectedLanguages: ocrResult.detectedLanguages,
        notes: ocrResult.notes,
        region: ocrResult.region,
        providerId: ocrResult.providerId,
        modelId: ocrResult.modelId,
        failureMessage:
            ocrResult.errorMessage ??
            'On-device ML Kit OCR is supported on Android and iOS devices.',
      );
    }

    if (ocrResult.status == OcrStatus.failed) {
      return ExtractedTextPassage(
        selectedText: '',
        pageNumber: ocrResult.pageNumber,
        bookId: ocrResult.bookId,
        isOcr: true,
        isUncertain: true,
        ocrMode: ocrResult.mode,
        detectedLanguages: ocrResult.detectedLanguages,
        notes: ocrResult.notes,
        region: ocrResult.region,
        providerId: ocrResult.providerId,
        modelId: ocrResult.modelId,
        failureMessage:
            ocrResult.errorMessage ?? 'OCR failed to read this page.',
      );
    }

    final cleanText = _normalizeWhitespace(ocrResult.text);
    final rawContext = ocrResult.blocks.length > 1
        ? ocrResult.blocks.map((b) => b.text).join('\n\n')
        : cleanText;
    final context = rawContext.isEmpty ? null : _capContext(rawContext);
    final isUncertain =
        cleanText.isEmpty ||
        assessNativeText(cleanText).quality != TextQuality.ok ||
        ocrResult.status != OcrStatus.success;

    return ExtractedTextPassage(
      selectedText: cleanText,
      surroundingContext: context,
      pageNumber: ocrResult.pageNumber,
      bookId: ocrResult.bookId,
      isOcr: true,
      isUncertain: isUncertain,
      ocrMode: ocrResult.mode,
      detectedLanguages: ocrResult.detectedLanguages,
      notes: ocrResult.notes,
      region: ocrResult.region,
      providerId: ocrResult.providerId,
      modelId: ocrResult.modelId,
    );
  }

  @override
  String? extractSurroundingContext({
    required String fullPageText,
    required String selectedText,
    int maxContextChars = 350,
  }) {
    if (fullPageText.trim().isEmpty) return null;

    final normFull = fullPageText.replaceAll(RegExp(r'\s+'), ' ');
    final normSelect = selectedText.replaceAll(RegExp(r'\s+'), ' ').trim();

    if (normSelect.isEmpty) {
      return normFull.length <= maxContextChars
          ? normFull
          : '${normFull.substring(0, maxContextChars)}...';
    }

    final index = normFull.toLowerCase().indexOf(normSelect.toLowerCase());
    if (index == -1) {
      return normFull.length <= maxContextChars
          ? normFull
          : '${normFull.substring(0, maxContextChars)}...';
    }

    final windowSize = maxContextChars ~/ 2;
    final start = max(0, index - windowSize);
    final end = min(normFull.length, index + normSelect.length + windowSize);

    int safeStart = start;
    while (safeStart > 0 && normFull[safeStart] != ' ') {
      safeStart--;
    }

    int safeEnd = end;
    while (safeEnd < normFull.length && normFull[safeEnd] != ' ') {
      safeEnd++;
    }

    final prefix = safeStart > 0 ? '...' : '';
    final suffix = safeEnd < normFull.length ? '...' : '';

    return '$prefix${normFull.substring(safeStart, safeEnd).trim()}$suffix';
  }

  String _normalizeWhitespace(String text) {
    return text.replaceAll(RegExp(r'[ \t]+'), ' ').trim();
  }
}
