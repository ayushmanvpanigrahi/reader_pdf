import 'dart:io';
import 'dart:math';

import 'package:pdfrx/pdfrx.dart';
import 'package:pdf_reader/core/utils/app_logger.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_page_result.dart';
import 'package:pdf_reader/features/ocr/domain/services/pdf_ocr_service.dart';
import 'package:pdf_reader/features/text_selection/domain/models/extracted_text_passage.dart';
import 'package:pdf_reader/features/text_selection/domain/services/text_extraction_service.dart';

class TextExtractionServiceImpl implements ITextExtractionService {
  static const int maxContextChars = 20000;
  final IPdfOcrService ocrService;

  TextExtractionServiceImpl({required this.ocrService});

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

    // If selection is empty or has suspicious glyphs, attempt OCR fallback
    if (cleanSelection.isEmpty || _isSuspiciousText(cleanSelection)) {
      AppLogger.info(
        '[TextExtractionService] Selection is empty/suspicious, routing to OCR fallback',
      );
      return extractViaOcr(
        bookId: bookId,
        filePath: filePath,
        pageNumber: pageNumber,
      );
    }

    // Load full page text from native pdfrx layer for surrounding context
    String? fullPageText;
    PdfDocument? document;
    try {
      if (File(filePath).existsSync()) {
        document = await PdfDocument.openFile(filePath);
        final pageIndex = (pageNumber - 1).clamp(0, document.pages.length - 1);
        final rawText = await document.pages[pageIndex].loadText();
        fullPageText = rawText?.fullText.trim();
      }
    } catch (e) {
      AppLogger.warning(
        '[TextExtractionService] Failed to load native page text: $e',
      );
    } finally {
      await document?.dispose();
    }

    final context = (fullPageText != null && fullPageText.isNotEmpty)
        ? _capContext(fullPageText)
        : null;

    return ExtractedTextPassage(
      selectedText: cleanSelection,
      surroundingContext: context,
      pageNumber: pageNumber,
      bookId: bookId,
      isOcr: false,
      isUncertain: false,
    );
  }

  @override
  Future<ExtractedTextPassage> extractViaOcr({
    required String bookId,
    required String filePath,
    required int pageNumber,
    OcrScript script = OcrScript.latin,
  }) async {
    AppLogger.info(
      '[TextExtractionService] Running OCR for book=$bookId page=$pageNumber',
    );
    final ocrResult = await ocrService.recognizePage(
      bookId: bookId,
      filePath: filePath,
      pageNumber: pageNumber,
      script: script,
    );

    if (ocrResult.status == OcrStatus.unsupported) {
      return ExtractedTextPassage(
        selectedText: '',
        pageNumber: pageNumber,
        bookId: bookId,
        isOcr: true,
        isUncertain: true,
        isUnsupported: true,
        failureMessage:
            ocrResult.errorMessage ??
            'On-device ML Kit OCR is supported on Android and iOS devices.',
      );
    }

    if (ocrResult.status == OcrStatus.failed) {
      return ExtractedTextPassage(
        selectedText: '',
        pageNumber: pageNumber,
        bookId: bookId,
        isOcr: true,
        isUncertain: true,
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
        _isSuspiciousText(cleanText) ||
        ocrResult.status != OcrStatus.success;

    return ExtractedTextPassage(
      selectedText: cleanText,
      surroundingContext: context,
      pageNumber: pageNumber,
      bookId: bookId,
      isOcr: true,
      isUncertain: isUncertain,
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

  bool _isSuspiciousText(String text) {
    if (text.contains('\uFFFD')) return true;
    final nonPrintable = text.runes.where((r) => r < 32 && r != 10 && r != 13);
    if (nonPrintable.length > text.length * 0.1) return true;
    return false;
  }

  String _normalizeWhitespace(String text) {
    return text.replaceAll(RegExp(r'[ \t]+'), ' ').trim();
  }
}
