import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../core/utils/app_logger.dart';
import '../../domain/models/ocr_page_result.dart';
import '../../domain/services/pdf_ocr_service.dart';

class MlKitOcrService implements IPdfOcrService {
  final Map<OcrScript, TextRecognizer> _recognizers = {};

  TextRecognitionScript _toPackageScript(OcrScript s) {
    return switch (s) {
      OcrScript.latin => TextRecognitionScript.latin,
      OcrScript.devanagari => TextRecognitionScript.devanagiri,
      OcrScript.chinese => TextRecognitionScript.chinese,
      OcrScript.japanese => TextRecognitionScript.japanese,
      OcrScript.korean => TextRecognitionScript.korean,
    };
  }

  TextRecognizer _recognizerFor(OcrScript script) {
    return _recognizers.putIfAbsent(
      script,
      () => TextRecognizer(script: _toPackageScript(script)),
    );
  }

  @override
  Future<OcrPageResult> recognizePage({
    required String bookId,
    required String filePath,
    required int pageNumber,
    OcrScript script = OcrScript.latin,
  }) async {
    final isMobile =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);

    if (!isMobile) {
      AppLogger.info(
        'ML Kit OCR invoked on non-mobile platform ($defaultTargetPlatform); returning unsupported status',
      );
      return OcrPageResult(
        bookId: bookId,
        pageNumber: pageNumber,
        text: '',
        source: OcrSource.ocr,
        status: OcrStatus.unsupported,
        errorMessage:
            'On-device ML Kit OCR is supported on Android and iOS devices.',
      );
    }

    final file = File(filePath);
    if (!await file.exists()) {
      return OcrPageResult(
        bookId: bookId,
        pageNumber: pageNumber,
        text: '',
        source: OcrSource.ocr,
        status: OcrStatus.failed,
        errorMessage: 'PDF document not found at $filePath',
      );
    }

    PdfDocument? document;
    PdfImage? pdfImage;
    File? tempFile;

    try {
      AppLogger.info(
        '[MlKitOcrService] Starting OCR render for book=$bookId page=$pageNumber',
      );
      document = await PdfDocument.openFile(filePath);
      final pageIndex = (pageNumber - 1).clamp(0, document.pages.length - 1);
      final page = document.pages[pageIndex];

      // Render at a clear 2x scale for sharp OCR accuracy, capped to 2048px max
      final targetWidth = (page.width * 2.0).clamp(1000.0, 2048.0);
      final targetHeight = (page.height * 2.0).clamp(1000.0, 2048.0);

      pdfImage = await page.render(
        fullWidth: targetWidth,
        fullHeight: targetHeight,
      );

      if (pdfImage == null) {
        return OcrPageResult(
          bookId: bookId,
          pageNumber: pageNumber,
          text: '',
          source: OcrSource.ocr,
          status: OcrStatus.failed,
          errorMessage: 'Failed to render PDF page image for OCR',
        );
      }

      // Encode rendered BGRA pixels to PNG for ML Kit
      final pngBytes = await _encodeToPng(
        pdfImage.pixels,
        pdfImage.width,
        pdfImage.height,
      );

      final tempDir = await getTemporaryDirectory();
      final tempPath = p.join(
        tempDir.path,
        'ocr_${bookId}_p${pageNumber}_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      tempFile = File(tempPath);
      await tempFile.writeAsBytes(pngBytes, flush: true);

      final inputImage = InputImage.fromFilePath(tempPath);
      final recognizer = _recognizerFor(script);
      final recognizedText = await recognizer.processImage(inputImage);

      final fullText = recognizedText.text.trim();
      final blocks = recognizedText.blocks.map((block) {
        return OcrBlock(
          text: block.text,
          lines: block.lines.map((l) => l.text).toList(),
        );
      }).toList();

      AppLogger.info(
        '[MlKitOcrService] OCR completed for page=$pageNumber: ${fullText.length} chars, ${blocks.length} blocks',
      );

      if (fullText.isEmpty) {
        return OcrPageResult(
          bookId: bookId,
          pageNumber: pageNumber,
          text: '',
          blocks: const [],
          source: OcrSource.ocr,
          status: OcrStatus.empty,
        );
      }

      return OcrPageResult(
        bookId: bookId,
        pageNumber: pageNumber,
        text: fullText,
        blocks: blocks,
        source: OcrSource.ocr,
        status: OcrStatus.success,
      );
    } catch (e, stack) {
      AppLogger.error(
        '[MlKitOcrService] OCR recognition failed',
        error: e,
        stackTrace: stack,
      );
      return OcrPageResult(
        bookId: bookId,
        pageNumber: pageNumber,
        text: '',
        source: OcrSource.ocr,
        status: OcrStatus.failed,
        errorMessage: 'OCR recognition failed: $e',
      );
    } finally {
      pdfImage?.dispose();
      await document?.dispose();
      if (tempFile != null) {
        try {
          if (await tempFile.exists()) {
            await tempFile.delete();
          }
        } catch (_) {}
      }
    }
  }

  Future<Uint8List> _encodeToPng(
    Uint8List bgraPixels,
    int width,
    int height,
  ) async {
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      bgraPixels,
      width,
      height,
      ui.PixelFormat.bgra8888,
      completer.complete,
    );
    final uiImage = await completer.future;
    final byteData = await uiImage.toByteData(format: ui.ImageByteFormat.png);
    uiImage.dispose();
    return byteData!.buffer.asUint8List();
  }

  @override
  Future<void> dispose() async {
    for (final r in _recognizers.values) {
      await r.close();
    }
    _recognizers.clear();
  }
}
