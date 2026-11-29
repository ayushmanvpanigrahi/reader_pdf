import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../core/utils/app_logger.dart';
import '../../domain/models/ocr_capabilities.dart';
import '../../domain/models/ocr_page_result.dart';
import '../../domain/models/ocr_region.dart';
import '../../domain/services/pdf_ocr_service.dart';
import '../../domain/services/ocr_render_size.dart';
import '../../domain/services/ocr_result_cache.dart';
import '../../domain/services/ocr_text_merge.dart';
import 'ml_kit_script_recognizer.dart';
import 'pdf_ocr_image_renderer.dart' show encodeOcrPng;

typedef ScriptRecognizerFactory = ScriptTextRecognizer Function(
  OcrEngineScript script,
);

typedef PagePngRenderer = Future<File?> Function({
  required String bookId,
  required String filePath,
  required int pageNumber,
  OcrRegion? region,
});

class MlKitOcrService implements IPdfOcrService {
  MlKitOcrService({
    ScriptRecognizerFactory? recognizerFactory,
    this.pageRenderer,
    this.platformOverride,
    this.isWebOverride,
    IOcrResultCache? cache,
  }) : _recognizerFactory = recognizerFactory ?? MlKitScriptRecognizer.new,
       cache = cache ?? InMemoryOcrResultCache();

  /// Bump whenever the recognizer model or merge/order algorithm changes.
  static const String engineVersion = 'mlkit-v2-1.0.3/deva-16.0.1/ocr2';
  static const int defaultLongSidePx = defaultOcrLongSidePx;

  final ScriptRecognizerFactory _recognizerFactory;
  final PagePngRenderer? pageRenderer;
  final TargetPlatform? platformOverride;
  final bool? isWebOverride;
  final IOcrResultCache cache;

  final Map<OcrEngineScript, ScriptTextRecognizer> _recognizers =
      <OcrEngineScript, ScriptTextRecognizer>{};

  ScriptTextRecognizer _recognizerFor(OcrEngineScript script) {
    return _recognizers.putIfAbsent(script, () => _recognizerFactory(script));
  }

  OcrScriptMode _resolveMode(OcrScript script, OcrScriptMode? mode) {
    if (mode != null) return mode;
    return switch (script) {
      OcrScript.devanagari => OcrScriptMode.devanagari,
      _ => OcrScriptMode.latin,
    };
  }

  @override
  Future<OcrPageResult> recognizePage({
    required String bookId,
    required String filePath,
    required int pageNumber,
    OcrScript script = OcrScript.latin,
    OcrScriptMode? mode,
  }) async {
    return _recognize(
      bookId: bookId,
      filePath: filePath,
      pageNumber: pageNumber,
      region: null,
      script: script,
      mode: mode,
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
    if (!region.isValid) {
      const msg = 'The selected area is too small. Drag a larger rectangle.';
      AppLogger.info('[MlKitOcrService] Invalid region ignored');
      return _result(
        bookId: bookId,
        pageNumber: pageNumber,
        mode: _resolveMode(script, mode),
        region: region,
        status: OcrStatus.failed,
        errorMessage: msg,
        notes: <String>[msg],
      );
    }

    return _recognize(
      bookId: bookId,
      filePath: filePath,
      pageNumber: pageNumber,
      region: region,
      script: script,
      mode: mode,
    );
  }

  Future<OcrPageResult> _recognize({
    required String bookId,
    required String filePath,
    required int pageNumber,
    required OcrRegion? region,
    OcrScript script = OcrScript.latin,
    OcrScriptMode? mode,
  }) async {
    final effectiveMode = _resolveMode(script, mode);

    if (effectiveMode == OcrScriptMode.enhancedCloud) {
      const msg = 'Enhanced cloud OCR is not enabled.';
      return _result(
        bookId: bookId,
        pageNumber: pageNumber,
        mode: effectiveMode,
        region: region,
        status: OcrStatus.unsupported,
        errorMessage: msg,
        notes: <String>[msg],
      );
    }

    final available = OcrCapabilities.onDevice(
      platformOverride: platformOverride,
      isWebOverride: isWebOverride,
    );

    if (available.isEmpty) {
      const msg =
          'On-device ML Kit OCR is supported on Android and iOS devices.';
      return _result(
        bookId: bookId,
        pageNumber: pageNumber,
        mode: effectiveMode,
        region: region,
        status: OcrStatus.unsupported,
        errorMessage: msg,
        notes: <String>[msg],
      );
    }

    final wanted = switch (effectiveMode) {
      OcrScriptMode.latin => const <OcrEngineScript>{OcrEngineScript.latin},
      OcrScriptMode.devanagari => const <OcrEngineScript>{
        OcrEngineScript.devanagari,
      },
      OcrScriptMode.auto => const <OcrEngineScript>{
        OcrEngineScript.latin,
        OcrEngineScript.devanagari,
      },
      OcrScriptMode.enhancedCloud => const <OcrEngineScript>{},
    };

    final notes = <String>[];
    if (region != null) {
      notes.add('Cropped OCR from the selected area.');
    }
    final usable = wanted.where(available.contains).toList(growable: false);
    if (wanted.contains(OcrEngineScript.devanagari) &&
        !usable.contains(OcrEngineScript.devanagari)) {
      notes.add("Devanagari OCR isn't available in this build/device.");
    }
    if (wanted.contains(OcrEngineScript.latin) &&
        !usable.contains(OcrEngineScript.latin)) {
      notes.add("Latin OCR isn't available in this build/device.");
    }
    if (usable.isEmpty) {
      return _result(
        bookId: bookId,
        pageNumber: pageNumber,
        mode: effectiveMode,
        region: region,
        status: OcrStatus.unsupported,
        errorMessage: notes.isEmpty ? 'OCR is unavailable.' : notes.first,
        notes: notes,
      );
    }

    final cacheKey = OcrCacheKey(
      bookId: bookId,
      filePath: filePath,
      pageNumber: pageNumber,
      mode: effectiveMode,
      region: region,
      engineVersion: engineVersion,
      contentVersion: _contentVersion(filePath),
    );
    final cached = cache.get(cacheKey);
    if (cached != null) {
      AppLogger.info(
        '[MlKitOcrService] Cache hit book=$bookId page=$pageNumber '
        'mode=${effectiveMode.name} area=${region != null}',
      );
      return cached;
    }

    File? tempFile;
    try {
      tempFile = await (pageRenderer != null
          ? pageRenderer!(
              bookId: bookId,
              filePath: filePath,
              pageNumber: pageNumber,
              region: region,
            )
          : _renderPdfPageToTempPng(
              bookId: bookId,
              filePath: filePath,
              pageNumber: pageNumber,
              region: region,
            ));

      if (tempFile == null) {
        return _result(
          bookId: bookId,
          pageNumber: pageNumber,
          mode: effectiveMode,
          region: region,
          status: OcrStatus.failed,
          errorMessage: 'Failed to render PDF page image for OCR.',
        );
      }

      final inputImage = InputImage.fromFilePath(tempFile.path);
      final recognition = await _recognizeScripts(inputImage, usable, notes);

      if (recognition.succeeded == 0) {
        final unsupported = recognition.unavailable == usable.length;
        return _result(
          bookId: bookId,
          pageNumber: pageNumber,
          mode: effectiveMode,
          region: region,
          status: unsupported ? OcrStatus.unsupported : OcrStatus.failed,
          errorMessage: unsupported
              ? (notes.isEmpty ? 'OCR model is unavailable.' : notes.first)
              : 'OCR recognition failed.',
          notes: notes,
        );
      }

      final latinLines = <OcrLine>[];
      final devaLines = <OcrLine>[];
      for (final line in recognition.lines) {
        if (line.script == OcrEngineScript.devanagari) {
          devaLines.add(line);
        } else {
          latinLines.add(line);
        }
      }

      final rows = orderForReading(mergeScripts(latinLines, devaLines));
      final text = rowsToText(rows);
      final blocks = rows
          .map(
            (row) => OcrBlock(
              text: row.map((line) => line.text).join(' '),
              lines: row.map((line) => line.text).toList(growable: false),
            ),
          )
          .toList(growable: false);
      final scriptsUsed = recognition.lines.map((line) => line.script).toSet();
      final detectedLanguages = <String>{
        for (final line in recognition.lines) ...line.languages,
      };

      AppLogger.info(
        '[MlKitOcrService] OCR page=$pageNumber mode=${effectiveMode.name} '
        'area=${region?.cacheKey ?? 'page'} scripts=$scriptsUsed '
        'lines=${recognition.lines.length} rows=${rows.length} '
        'langs=$detectedLanguages',
      );

      if (text.isEmpty) {
        final empty = _result(
          bookId: bookId,
          pageNumber: pageNumber,
          text: '',
          blocks: blocks,
          lines: recognition.lines,
          mode: effectiveMode,
          region: region,
          scriptsUsed: scriptsUsed,
          detectedLanguages: detectedLanguages,
          status: OcrStatus.empty,
          notes: notes,
        );
        cache.put(cacheKey, empty);
        return empty;
      }

      final success = _result(
        bookId: bookId,
        pageNumber: pageNumber,
        text: text,
        blocks: blocks,
        lines: recognition.lines,
        mode: effectiveMode,
        region: region,
        scriptsUsed: scriptsUsed,
        detectedLanguages: detectedLanguages,
        status: OcrStatus.success,
        notes: notes,
      );
      cache.put(cacheKey, success);
      return success;
    } on OcrScriptUnavailable catch (error) {
      AppLogger.warning(
        '[MlKitOcrService] Script unavailable: ${error.script.name}',
      );
      return _result(
        bookId: bookId,
        pageNumber: pageNumber,
        mode: effectiveMode,
        region: region,
        status: OcrStatus.unsupported,
        errorMessage: error.message,
        notes: <String>[...notes, error.message],
      );
    } catch (error, stack) {
      AppLogger.error(
        '[MlKitOcrService] OCR recognition failed',
        error: error,
        stackTrace: stack,
      );
      return _result(
        bookId: bookId,
        pageNumber: pageNumber,
        mode: effectiveMode,
        region: region,
        status: OcrStatus.failed,
        errorMessage: 'OCR recognition failed: $error',
        notes: notes,
      );
    } finally {
      if (tempFile != null) {
        try {
          if (await tempFile.exists()) {
            await tempFile.delete();
          }
        } catch (_) {}
      }
    }
  }

  Future<_RecognitionOutcome> _recognizeScripts(
    InputImage image,
    List<OcrEngineScript> scripts,
    List<String> notes,
  ) async {
    if (scripts.length == 1) {
      final lines = await _recognizerFor(scripts.single).recognize(image);
      return _RecognitionOutcome(lines: lines, succeeded: 1);
    }

    // Auto mode: run available recognizers concurrently. A missing or failing
    // script is downgraded to a note so the other script can still be used.
    final results = await Future.wait(
      scripts.map(
        (script) => _recognizerFor(script)
            .recognize(image)
            .then(
              (lines) => _ScriptRecognition.success(script, lines),
              onError: (Object error, StackTrace stack) =>
                  _ScriptRecognition.failure(script, error),
            ),
      ),
    );

    final lines = <OcrLine>[];
    var succeeded = 0;
    var unavailable = 0;
    for (final result in results) {
      if (result.error == null) {
        succeeded++;
        lines.addAll(result.lines);
        continue;
      }
      final error = result.error!;
      if (error is OcrScriptUnavailable) {
        unavailable++;
        notes.add(error.message);
      } else {
        notes.add('${result.script.name} OCR failed: $error');
      }
    }
    return _RecognitionOutcome(
      lines: lines,
      succeeded: succeeded,
      unavailable: unavailable,
    );
  }

  OcrPageResult _result({
    required String bookId,
    required int pageNumber,
    required OcrScriptMode mode,
    required OcrStatus status,
    OcrRegion? region,
    String text = '',
    List<OcrBlock> blocks = const <OcrBlock>[],
    List<OcrLine> lines = const <OcrLine>[],
    Set<OcrEngineScript> scriptsUsed = const <OcrEngineScript>{},
    Set<String> detectedLanguages = const <String>{},
    String? errorMessage,
    List<String> notes = const <String>[],
  }) {
    return OcrPageResult(
      bookId: bookId,
      pageNumber: pageNumber,
      text: text,
      blocks: blocks,
      lines: lines,
      mode: mode,
      scriptsUsed: scriptsUsed,
      detectedLanguages: detectedLanguages,
      source: OcrSource.ocr,
      status: status,
      errorMessage: errorMessage,
      notes: notes,
      region: region,
    );
  }

  String _contentVersion(String filePath) {
    final file = File(filePath);
    if (!file.existsSync()) return 'missing';
    try {
      final stat = file.statSync();
      return '${stat.size}-${stat.modified.microsecondsSinceEpoch}';
    } catch (_) {
      return 'unknown';
    }
  }

  Future<File?> _renderPdfPageToTempPng({
    required String bookId,
    required String filePath,
    required int pageNumber,
    OcrRegion? region,
  }) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw FileSystemException('PDF document not found', filePath);
    }

    PdfDocument? document;
    PdfImage? pdfImage;
    try {
      document = await PdfDocument.openFile(filePath);
      if (document.pages.isEmpty) return null;
      final pageIndex = (pageNumber - 1).clamp(0, document.pages.length - 1);
      final page = await document.pages[pageIndex].ensureLoaded();
      final pageSize = ui.Size(page.width, page.height);

      if (region == null) {
        final size = resolveOcrRenderSize(
          pageWidth: pageSize.width,
          pageHeight: pageSize.height,
          longSidePx: defaultLongSidePx,
        );
        pdfImage = await page.render(
          fullWidth: size.width.roundToDouble(),
          fullHeight: size.height.roundToDouble(),
          backgroundColor: 0xFFFFFFFF,
        );
      } else {
        final clamped = region.clampedToPages(pageSize);
        final crop = resolveOcrRegionRender(
          pageSize: pageSize,
          region: clamped,
          longSidePx: defaultLongSidePx,
        );
        // Only the crop is rasterized; fullWidth/fullHeight just place it in
        // the virtual full-page pixel grid. See guide §6.
        pdfImage = await page.render(
          x: crop.x,
          y: crop.y,
          width: crop.width,
          height: crop.height,
          fullWidth: crop.fullWidth,
          fullHeight: crop.fullHeight,
          backgroundColor: 0xFFFFFFFF,
        );
      }
      if (pdfImage == null) return null;

      final pngBytes = await encodeOcrPng(
        pdfImage.pixels,
        pdfImage.width,
        pdfImage.height,
      );

      final tempDir = await getTemporaryDirectory();
      final suffix = region == null ? '' : '_area${region.cacheKey.hashCode}';
      final tempPath = p.join(
        tempDir.path,
        'ocr_${bookId}_p${pageNumber}_$suffix'
        '${DateTime.now().millisecondsSinceEpoch}.png',
      );
      final tempFile = File(tempPath);
      await tempFile.writeAsBytes(pngBytes, flush: true);
      return tempFile;
    } finally {
      pdfImage?.dispose();
      await document?.dispose();
    }
  }

  @override
  Future<void> clearCache({String? bookId}) async {
    cache.removeWhere(bookId: bookId);
  }

  @override
  Future<void> dispose() async {
    for (final recognizer in _recognizers.values) {
      await recognizer.close();
    }
    _recognizers.clear();
    cache.clear();
  }
}

class _ScriptRecognition {
  const _ScriptRecognition._({
    required this.script,
    this.lines = const <OcrLine>[],
    this.error,
  });

  final OcrEngineScript script;
  final List<OcrLine> lines;
  final Object? error;

  static _ScriptRecognition success(
    OcrEngineScript script,
    List<OcrLine> lines,
  ) => _ScriptRecognition._(script: script, lines: lines);

  static _ScriptRecognition failure(OcrEngineScript script, Object error) =>
      _ScriptRecognition._(script: script, error: error);
}

class _RecognitionOutcome {
  const _RecognitionOutcome({
    required this.lines,
    required this.succeeded,
    this.unavailable = 0,
  });

  final List<OcrLine> lines;
  final int succeeded;
  final int unavailable;
}
