import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:pdf_reader/features/ocr/domain/models/ocr_capabilities.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_page_result.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_region.dart';
import 'package:pdf_reader/features/text_selection/domain/models/extracted_text_passage.dart';
import 'package:pdf_reader/features/text_selection/domain/models/native_text_assessment.dart';
import 'package:pdf_reader/features/text_selection/domain/native_text_quality.dart';
import 'package:pdf_reader/features/text_selection/domain/services/text_extraction_service.dart';
import 'package:pdf_reader/features/text_selection/presentation/cubit/text_selection_cubit.dart';
import 'package:pdf_reader/features/text_selection/presentation/cubit/text_selection_state.dart';

class _FakeExtractionService implements ITextExtractionService {
  Future<ExtractedTextPassage> Function()? onOcr;
  Future<ExtractedTextPassage> Function(OcrRegion region)? onRegion;
  Future<ExtractedTextPassage> Function(String raw)? onSelection;
  Future<ExtractedTextPassage> Function({
    required Uint8List imagePng,
    required String providerId,
    required String modelId,
    OcrRegion? region,
    CancelToken? cancelToken,
  })?
  onEnhanced;

  @override
  Future<ExtractedTextPassage> extractFromSelection({
    required String bookId,
    required String filePath,
    required int pageNumber,
    required String rawSelectedText,
  }) {
    if (onSelection != null) return onSelection!(rawSelectedText);
    return Future.value(
      ExtractedTextPassage(
        selectedText: rawSelectedText,
        surroundingContext: 'Full page context around $rawSelectedText',
        pageNumber: pageNumber,
        bookId: bookId,
      ),
    );
  }

  @override
  Future<ExtractedTextPassage> extractViaOcr({
    required String bookId,
    required String filePath,
    required int pageNumber,
    OcrScript script = OcrScript.latin,
    OcrScriptMode? mode,
  }) {
    if (onOcr != null) return onOcr!();
    return Future.value(
      ExtractedTextPassage(
        selectedText: 'Line one\nLine two',
        surroundingContext: 'Page OCR context',
        pageNumber: pageNumber,
        bookId: bookId,
        isOcr: true,
      ),
    );
  }

  @override
  Future<ExtractedTextPassage> extractFromRegion({
    required String bookId,
    required String filePath,
    required int pageNumber,
    required OcrRegion region,
    OcrScript script = OcrScript.latin,
    OcrScriptMode? mode,
  }) {
    if (onRegion != null) return onRegion!(region);
    return Future.value(
      ExtractedTextPassage(
        selectedText: 'Area verse',
        surroundingContext: 'Area OCR context',
        pageNumber: pageNumber,
        bookId: bookId,
        isOcr: true,
        region: region,
        notes: const <String>['Cropped OCR from the selected area.'],
      ),
    );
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
  }) {
    if (onEnhanced != null) {
      return onEnhanced!(
        imagePng: imagePng,
        providerId: providerId,
        modelId: modelId,
        region: region,
        cancelToken: cancelToken,
      );
    }
    return Future.value(
      ExtractedTextPassage(
        selectedText: 'AI-transcribed passage',
        pageNumber: pageNumber,
        bookId: bookId,
        isOcr: true,
        ocrMode: OcrScriptMode.enhancedCloud,
        region: region,
        providerId: providerId,
        modelId: modelId,
        notes: const <String>['AI-transcribed — may contain errors.'],
      ),
    );
  }

  @override
  Future<NativeTextAssessment> assessPageText({
    required String filePath,
    required int pageNumber,
  }) async => const NativeTextAssessment(
    quality: TextQuality.ok,
    reason: null,
    text: 'Page OCR context',
  );

  @override
  String? extractSurroundingContext({
    required String fullPageText,
    required String selectedText,
    int maxContextChars = 350,
  }) => fullPageText;
}

void main() {
  test('revision bumps only on programmatic edits, not updateText', () async {
    final service = _FakeExtractionService();
    final cubit = TextSelectionCubit(extractionService: service);

    await cubit.runOcr(bookId: 'b1', filePath: 'a.pdf', pageNumber: 1);
    final loaded = cubit.state as TextSelectionSuccess;
    final rev1 = loaded.revision;
    expect(loaded.passage.selectedText, 'Line one\nLine two');

    cubit.updateText('Line one\nLine two edited');
    final typed = cubit.state as TextSelectionSuccess;
    expect(typed.revision, rev1);
    expect(typed.isUserEdited, isTrue);

    cubit.convertToSingleLine();
    final converted = cubit.state as TextSelectionSuccess;
    expect(converted.passage.selectedText, 'Line one Line two edited');
    expect(converted.revision, rev1 + 1);
    expect(converted.canUndo, isTrue);

    cubit.undo();
    final undone = cubit.state as TextSelectionSuccess;
    expect(undone.passage.selectedText, 'Line one\nLine two edited');
    expect(undone.revision, rev1 + 2);
    expect(undone.canUndo, isFalse);

    await cubit.close();
  });

  test('undo stack supports depth >= 5 and setPassageFromContext', () async {
    final service = _FakeExtractionService();
    final cubit = TextSelectionCubit(extractionService: service);

    await cubit.processSelection(
      bookId: 'b1',
      filePath: 'a.pdf',
      pageNumber: 2,
      rawSelectedText: 'Initial',
    );

    for (var i = 1; i <= 6; i++) {
      cubit.setPassageFromContext('Context $i');
    }

    var state = cubit.state as TextSelectionSuccess;
    expect(state.passage.selectedText, 'Context 6');
    expect(state.canUndo, isTrue);

    for (var i = 5; i >= 1; i--) {
      cubit.undo();
      state = cubit.state as TextSelectionSuccess;
      expect(state.passage.selectedText, 'Context $i');
    }
    cubit.undo();
    state = cubit.state as TextSelectionSuccess;
    expect(state.passage.selectedText, 'Initial');
    expect(state.canUndo, isFalse);

    await cubit.close();
  });

  test('stale OCR result is ignored after cancel or close', () async {
    final completer = Completer<ExtractedTextPassage>();
    final service = _FakeExtractionService()..onOcr = () => completer.future;
    final cubit = TextSelectionCubit(extractionService: service);

    final future = cubit.runOcr(bookId: 'b1', filePath: 'a.pdf', pageNumber: 3);
    expect(cubit.state, isA<TextSelectionLoading>());

    cubit.cancelActiveOperation(bookId: 'b1', pageNumber: 3);
    expect(cubit.state, isA<TextSelectionEmpty>());

    completer.complete(
      const ExtractedTextPassage(
        selectedText: 'Late text',
        pageNumber: 3,
        bookId: 'b1',
        isOcr: true,
      ),
    );
    await future;
    expect(cubit.state, isA<TextSelectionEmpty>());

    // Also verify nothing emits after close.
    final completer2 = Completer<ExtractedTextPassage>();
    service.onOcr = () => completer2.future;
    final future2 = cubit.runOcr(
      bookId: 'b1',
      filePath: 'a.pdf',
      pageNumber: 4,
    );
    await cubit.close();
    completer2.complete(
      const ExtractedTextPassage(
        selectedText: 'After close',
        pageNumber: 4,
        bookId: 'b1',
        isOcr: true,
      ),
    );
    await future2;
    expect(cubit.isClosed, isTrue);
  });

  test(
    'setOcrMode and runOcr(mode:) propagate mode and ignore stale mode results',
    () async {
      final firstCompleter = Completer<ExtractedTextPassage>();
      final secondCompleter = Completer<ExtractedTextPassage>();
      var callCount = 0;

      final service = _FakeExtractionService()
        ..onOcr = () {
          callCount++;
          return callCount == 1
              ? firstCompleter.future
              : secondCompleter.future;
        };
      final cubit = TextSelectionCubit(extractionService: service);

      cubit.setOcrMode(OcrScriptMode.devanagari);
      expect(cubit.selectedOcrMode, OcrScriptMode.devanagari);

      final f1 = cubit.runOcr(
        bookId: 'b1',
        filePath: 'a.pdf',
        pageNumber: 7,
        mode: OcrScriptMode.latin,
      );
      final f2 = cubit.runOcr(
        bookId: 'b1',
        filePath: 'a.pdf',
        pageNumber: 7,
        mode: OcrScriptMode.devanagari,
      );

      secondCompleter.complete(
        const ExtractedTextPassage(
          selectedText: 'भूमिरापोऽनलो वायुः',
          pageNumber: 7,
          bookId: 'b1',
          isOcr: true,
          ocrMode: OcrScriptMode.devanagari,
          detectedLanguages: {'hi'},
        ),
      );
      await f2;

      firstCompleter.complete(
        const ExtractedTextPassage(
          selectedText: 'Stale latin result',
          pageNumber: 7,
          bookId: 'b1',
          isOcr: true,
          ocrMode: OcrScriptMode.latin,
        ),
      );
      await f1;

      final current = cubit.state as TextSelectionSuccess;
      expect(current.ocrMode, OcrScriptMode.devanagari);
      expect(current.detectedLanguages, {'hi'});
      expect(current.passage.selectedText, 'भूमिरापोऽनलो वायुः');
      await cubit.close();
    },
  );

  test(
    'setOcrMode and runOcr(mode:) propagate mode and ignore stale mode results',
    () async {
      final firstCompleter = Completer<ExtractedTextPassage>();
      final secondCompleter = Completer<ExtractedTextPassage>();
      var callCount = 0;

      final service = _FakeExtractionService()
        ..onOcr = () {
          callCount++;
          return callCount == 1
              ? firstCompleter.future
              : secondCompleter.future;
        };
      final cubit = TextSelectionCubit(extractionService: service);

      cubit.setOcrMode(OcrScriptMode.devanagari);
      expect(cubit.selectedOcrMode, OcrScriptMode.devanagari);

      final f1 = cubit.runOcr(
        bookId: 'b1',
        filePath: 'a.pdf',
        pageNumber: 7,
        mode: OcrScriptMode.latin,
      );
      final f2 = cubit.runOcr(
        bookId: 'b1',
        filePath: 'a.pdf',
        pageNumber: 7,
        mode: OcrScriptMode.devanagari,
      );

      secondCompleter.complete(
        const ExtractedTextPassage(
          selectedText: 'भूमिरापोऽनलो वायुः',
          pageNumber: 7,
          bookId: 'b1',
          isOcr: true,
          ocrMode: OcrScriptMode.devanagari,
          detectedLanguages: {'hi'},
        ),
      );
      await f2;

      firstCompleter.complete(
        const ExtractedTextPassage(
          selectedText: 'Stale latin result',
          pageNumber: 7,
          bookId: 'b1',
          isOcr: true,
          ocrMode: OcrScriptMode.latin,
        ),
      );
      await f1;

      final current = cubit.state as TextSelectionSuccess;
      expect(current.ocrMode, OcrScriptMode.devanagari);
      expect(current.detectedLanguages, {'hi'});
      expect(current.passage.selectedText, 'भूमिरापोऽनलो वायुः');
      await cubit.close();
    },
  );

  test('remembers the selected OCR mode across cubit instances', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final service = _FakeExtractionService();

    final cubit = TextSelectionCubit(extractionService: service, prefs: prefs);
    cubit.setOcrMode(OcrScriptMode.devanagari);
    expect(prefs.getString(TextSelectionCubit.preferredModeKey), 'devanagari');
    await cubit.close();

    final restored = TextSelectionCubit(
      extractionService: service,
      prefs: prefs,
    );
    expect(restored.selectedOcrMode, OcrScriptMode.devanagari);
    await restored.close();
  });

  test('rescan keeps the previous result undoable', () async {
    var call = 0;
    final service = _FakeExtractionService()
      ..onOcr = () async {
        final text = call++ == 0 ? 'Original passage' : 'Rescanned passage';
        return ExtractedTextPassage(
          selectedText: text,
          pageNumber: 3,
          bookId: 'b1',
          isOcr: true,
        );
      };
    final cubit = TextSelectionCubit(extractionService: service);

    await cubit.runOcr(bookId: 'b1', filePath: 'a.pdf', pageNumber: 3);
    expect(cubit.currentPassageText, 'Original passage');
    expect(cubit.canRescan, isTrue);

    await cubit.rescanOcr(mode: OcrScriptMode.latin);
    final rescanned = cubit.state as TextSelectionSuccess;
    expect(rescanned.passage.selectedText, 'Rescanned passage');
    expect(rescanned.canUndo, isTrue);

    cubit.undo();
    expect(cubit.currentPassageText, 'Original passage');
    await cubit.close();
  });

  test(
    'area OCR re-scans the same crop and keeps the result undoable',
    () async {
      final regions = <OcrRegion>[];
      var call = 0;
      final service = _FakeExtractionService()
        ..onRegion = (region) async {
          regions.add(region);
          final text = call++ == 0 ? 'First crop' : 'Rescanned crop';
          return ExtractedTextPassage(
            selectedText: text,
            pageNumber: 5,
            bookId: 'b1',
            isOcr: true,
            region: region,
          );
        };
      final cubit = TextSelectionCubit(extractionService: service);
      const region = OcrRegion(rect: Rect.fromLTWH(12, 34, 200, 90));

      await cubit.runRegionOcr(
        bookId: 'b1',
        filePath: 'a.pdf',
        pageNumber: 5,
        region: region,
      );
      expect(cubit.canRescan, isTrue);
      await cubit.rescanOcr(mode: OcrScriptMode.devanagari);

      final rescanned = cubit.state as TextSelectionSuccess;
      expect(rescanned.passage.selectedText, 'Rescanned crop');
      expect(rescanned.passage.region, region);
      expect(rescanned.canUndo, isTrue);
      expect(regions, <OcrRegion>[region, region]);

      cubit.undo();
      expect(cubit.currentPassageText, 'First crop');
      await cubit.close();
    },
  );

  test('cleanupDevanagariPunctuation is explicit and undoable', () async {
    final service = _FakeExtractionService()
      ..onOcr = () async => const ExtractedTextPassage(
        selectedText: 'धर्मः |\nकर्म II',
        pageNumber: 4,
        bookId: 'b1',
        isOcr: true,
      );
    final cubit = TextSelectionCubit(extractionService: service);
    await cubit.runOcr(bookId: 'b1', filePath: 'a.pdf', pageNumber: 4);

    cubit.cleanupDevanagariPunctuation();
    expect(cubit.currentPassageText, 'धर्मः ।\nकर्म ॥');
    expect((cubit.state as TextSelectionSuccess).canUndo, isTrue);

    cubit.undo();
    expect(cubit.currentPassageText, 'धर्मः |\nकर्म II');
    await cubit.close();
  });

  test('enhanced OCR keeps the on-device result undoable and never downgrades on rescan', () async {
    var ocrCalls = 0;
    final service = _FakeExtractionService()
      ..onOcr = () {
        ocrCalls++;
        return Future.value(
          const ExtractedTextPassage(
            selectedText: 'On-device verse',
            pageNumber: 4,
            bookId: 'b1',
            isOcr: true,
          ),
        );
      }
      ..onEnhanced =
          ({
            required imagePng,
            required providerId,
            required modelId,
            region,
            cancelToken,
          }) async => ExtractedTextPassage(
            selectedText: 'भूमिरापोऽनलो वायुः',
            pageNumber: 4,
            bookId: 'b1',
            isOcr: true,
            ocrMode: OcrScriptMode.enhancedCloud,
            providerId: providerId,
            modelId: modelId,
            notes: const <String>['AI-transcribed — may contain errors.'],
          );

    final cubit = TextSelectionCubit(extractionService: service);
    await cubit.runOcr(bookId: 'b1', filePath: 'a.pdf', pageNumber: 4);
    await cubit.runEnhancedOcr(
      bookId: 'b1',
      filePath: 'a.pdf',
      pageNumber: 4,
      imagePng: Uint8List.fromList(<int>[1, 2, 3]),
      providerId: 'vision',
      modelId: 'vision-model',
    );

    final success = cubit.state as TextSelectionSuccess;
    expect(success.ocrMode, OcrScriptMode.enhancedCloud);
    expect(success.passage.providerId, 'vision');
    expect(success.passage.modelId, 'vision-model');
    expect(
      success.passage.notes,
      contains('AI-transcribed — may contain errors.'),
    );
    expect(cubit.previousPassageText, 'On-device verse');
    expect(success.canUndo, isTrue);

    final beforeRescan = cubit.state;
    await cubit.rescanOcr();
    expect(cubit.state, same(beforeRescan));
    expect(ocrCalls, 1);

    cubit.undo();
    expect(cubit.currentPassageText, 'On-device verse');
    await cubit.close();
  });

  test(
    'cancelling enhanced OCR ignores the late result and cancels Dio',
    () async {
      final completer = Completer<ExtractedTextPassage>();
      CancelToken? capturedToken;
      final service = _FakeExtractionService()
        ..onEnhanced =
            ({
              required imagePng,
              required providerId,
              required modelId,
              region,
              cancelToken,
            }) {
              capturedToken = cancelToken;
              return completer.future;
            };
      final cubit = TextSelectionCubit(extractionService: service);
      final token = CancelToken();

      final future = cubit.runEnhancedOcr(
        bookId: 'b1',
        filePath: 'a.pdf',
        pageNumber: 9,
        imagePng: Uint8List.fromList(<int>[1]),
        providerId: 'vision',
        modelId: 'vision-model',
        cancelToken: token,
      );
      expect(cubit.state, isA<TextSelectionLoading>());

      cubit.cancelActiveOperation(bookId: 'b1', pageNumber: 9);
      expect(token.isCancelled, isTrue);
      expect(capturedToken, same(token));

      completer.complete(
        const ExtractedTextPassage(
          selectedText: 'Late AI text',
          pageNumber: 9,
          bookId: 'b1',
          isOcr: true,
          ocrMode: OcrScriptMode.enhancedCloud,
        ),
      );
      await future;

      expect(cubit.state, isA<TextSelectionEmpty>());
      await cubit.close();
    },
  );
}
