import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:pdf_reader/features/ocr/data/services/ml_kit_ocr_service.dart';
import 'package:pdf_reader/features/ocr/data/services/ml_kit_script_recognizer.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_capabilities.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_page_result.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_region.dart';
import 'package:pdf_reader/features/ocr/domain/services/ocr_result_cache.dart';

class _FakeScriptRecognizer implements ScriptTextRecognizer {
  _FakeScriptRecognizer({
    required this.script,
    this.lines = const <OcrLine>[],
    this.errorToThrow,
  });

  @override
  final OcrEngineScript script;
  final List<OcrLine> lines;
  final Object? errorToThrow;
  bool closed = false;

  @override
  Future<List<OcrLine>> recognize(InputImage image) async {
    final err = errorToThrow;
    if (err != null) throw err;
    return lines;
  }

  @override
  Future<void> close() async {
    closed = true;
  }
}

void main() {
  group('OcrCapabilities', () {
    test('returns Latin + Devanagari on Android, Latin only on iOS, empty elsewhere', () {
      expect(
        OcrCapabilities.onDevice(
          platformOverride: TargetPlatform.android,
          isWebOverride: false,
        ),
        {OcrEngineScript.latin, OcrEngineScript.devanagari},
      );
      expect(
        OcrCapabilities.onDevice(
          platformOverride: TargetPlatform.iOS,
          isWebOverride: false,
        ),
        {OcrEngineScript.latin},
      );
      expect(
        OcrCapabilities.onDevice(
          platformOverride: TargetPlatform.windows,
          isWebOverride: false,
        ),
        isEmpty,
      );
      expect(
        OcrCapabilities.onDevice(
          platformOverride: TargetPlatform.android,
          isWebOverride: true,
        ),
        isEmpty,
      );
    });
  });

  group('MlKitOcrService (OCR-1)', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('ocr_service_test');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    Future<File> createTempPng() async {
      final f = File('${tempDir.path}${Platform.pathSeparator}page.png');
      await f.writeAsBytes(<int>[137, 80, 78, 71]);
      return f;
    }

    test(
      'runs single-script Devanagari mode on Android and deletes temp PNG',
      () async {
        File? createdFile;
        final devaRecognizer = _FakeScriptRecognizer(
          script: OcrEngineScript.devanagari,
          lines: const <OcrLine>[
            OcrLine(
              text: 'भूमिरापोऽनलो वायुः खं मनो बुद्धिरेव च ।',
              box: Rect.fromLTWH(10, 20, 300, 30),
              script: OcrEngineScript.devanagari,
              languages: <String>['hi'],
              confidence: 0.92,
            ),
          ],
        );

        final service = MlKitOcrService(
          platformOverride: TargetPlatform.android,
          isWebOverride: false,
          pageRenderer:
              ({
                required bookId,
                required filePath,
                required pageNumber,
                OcrRegion? region,
              }) async {
                createdFile = await createTempPng();
                return createdFile;
              },
          recognizerFactory: (_) => devaRecognizer,
        );

        final result = await service.recognizePage(
          bookId: 'b1',
          filePath: 'test.pdf',
          pageNumber: 7,
          mode: OcrScriptMode.devanagari,
        );

        expect(result.status, OcrStatus.success);
        expect(result.mode, OcrScriptMode.devanagari);
        expect(result.scriptsUsed, {OcrEngineScript.devanagari});
        expect(result.detectedLanguages, {'hi'});
        expect(result.text, contains('भूमिरापोऽनलो'));
        expect(await createdFile!.exists(), isFalse);

        await service.dispose();
        expect(devaRecognizer.closed, isTrue);
      },
    );

    test(
      'returns unsupported on iOS when Devanagari mode is requested',
      () async {
        final service = MlKitOcrService(
          platformOverride: TargetPlatform.iOS,
          isWebOverride: false,
          pageRenderer: ({
            required bookId,
            required filePath,
            required pageNumber,
            OcrRegion? region,
          }) => createTempPng(),
          recognizerFactory: (s) => _FakeScriptRecognizer(script: s),
        );

        final result = await service.recognizePage(
          bookId: 'b1',
          filePath: 'test.pdf',
          pageNumber: 1,
          mode: OcrScriptMode.devanagari,
        );

        expect(result.status, OcrStatus.unsupported);
        expect(result.notes, isNotEmpty);
        await service.dispose();
      },
    );

    test(
      'maps OcrScriptUnavailable to unsupported and still deletes temp PNG',
      () async {
        File? createdFile;
        final service = MlKitOcrService(
          platformOverride: TargetPlatform.android,
          isWebOverride: false,
          pageRenderer:
              ({
                required bookId,
                required filePath,
                required pageNumber,
                OcrRegion? region,
              }) async {
                createdFile = await createTempPng();
                return createdFile;
              },
          recognizerFactory: (s) => _FakeScriptRecognizer(
            script: s,
            errorToThrow: const OcrScriptUnavailable(
              'Missing Devanagari module',
              script: OcrEngineScript.devanagari,
            ),
          ),
        );

        final result = await service.recognizePage(
          bookId: 'b1',
          filePath: 'test.pdf',
          pageNumber: 1,
          mode: OcrScriptMode.devanagari,
        );

        expect(result.status, OcrStatus.unsupported);
        expect(result.errorMessage, contains('Missing Devanagari module'));
        expect(await createdFile!.exists(), isFalse);
        await service.dispose();
      },
    );

    test('auto mode merges both scripts and caches the page result', () async {
      final latinRecognizer = _FakeScriptRecognizer(
        script: OcrEngineScript.latin,
        lines: <OcrLine>[
          OcrLine(
            text: 'Bhagavad Gita 7.4',
            box: Rect.fromLTWH(0, 0, 300, 30),
            script: OcrEngineScript.latin,
          ),
          OcrLine(
            text: 'English context',
            box: Rect.fromLTWH(0, 50, 300, 30),
            script: OcrEngineScript.latin,
          ),
        ],
      );
      final devaRecognizer = _FakeScriptRecognizer(
        script: OcrEngineScript.devanagari,
        lines: <OcrLine>[
          OcrLine(
            text: 'भूमिरापोऽनलो वायुः',
            box: Rect.fromLTWH(0, 100, 300, 30),
            script: OcrEngineScript.devanagari,
            languages: <String>['hi'],
          ),
        ],
      );

      var renderCount = 0;
      final cache = InMemoryOcrResultCache();
      final service = MlKitOcrService(
        platformOverride: TargetPlatform.android,
        isWebOverride: false,
        cache: cache,
        pageRenderer:
            ({
              required bookId,
              required filePath,
              required pageNumber,
              OcrRegion? region,
            }) async {
              renderCount++;
              return createTempPng();
            },
        recognizerFactory: (script) =>
            script == OcrEngineScript.latin ? latinRecognizer : devaRecognizer,
      );

      final result = await service.recognizePage(
        bookId: 'b1',
        filePath: 'test.pdf',
        pageNumber: 7,
        mode: OcrScriptMode.auto,
      );

      expect(result.status, OcrStatus.success);
      expect(result.mode, OcrScriptMode.auto);
      expect(result.scriptsUsed, {
        OcrEngineScript.latin,
        OcrEngineScript.devanagari,
      });
      expect(result.detectedLanguages, {'hi'});
      expect(result.text, contains('Bhagavad Gita 7.4'));
      expect(result.text, contains('भूमिरापोऽनलो वायुः'));
      expect(
        result.text.indexOf('Bhagavad Gita 7.4'),
        lessThan(result.text.indexOf('भूमिरापोऽनलो वायुः')),
      );
      expect(renderCount, 1);

      final cached = await service.recognizePage(
        bookId: 'b1',
        filePath: 'test.pdf',
        pageNumber: 7,
        mode: OcrScriptMode.auto,
      );
      expect(cached, same(result));
      expect(renderCount, 1);

      await service.clearCache(bookId: 'b1');
      await service.recognizePage(
        bookId: 'b1',
        filePath: 'test.pdf',
        pageNumber: 7,
        mode: OcrScriptMode.auto,
      );
      expect(renderCount, 2);

      await service.dispose();
    });

    test(
      'region OCR renders the crop, labels it, and caches separately',
      () async {
        final recognizer = _FakeScriptRecognizer(
          script: OcrEngineScript.latin,
          lines: const <OcrLine>[
            OcrLine(
              text: 'Bhagavad Gita 7.4',
              box: Rect.fromLTWH(0, 0, 200, 30),
              script: OcrEngineScript.latin,
            ),
          ],
        );
        OcrRegion? renderedRegion;
        var renderCount = 0;
        final service = MlKitOcrService(
          platformOverride: TargetPlatform.android,
          isWebOverride: false,
          pageRenderer:
              ({
                required bookId,
                required filePath,
                required pageNumber,
                OcrRegion? region,
              }) async {
                renderCount++;
                renderedRegion = region;
                return createTempPng();
              },
          recognizerFactory: (_) => recognizer,
        );
        const region = OcrRegion(rect: Rect.fromLTWH(10, 20, 300, 120));

        final cropped = await service.recognizeRegion(
          bookId: 'b1',
          filePath: 'test.pdf',
          pageNumber: 7,
          region: region,
          mode: OcrScriptMode.latin,
        );

        expect(renderedRegion, region);
        expect(cropped.region, region);
        expect(cropped.status, OcrStatus.success);
        expect(
          cropped.notes.any((note) => note.contains('selected area')),
          isTrue,
        );
        expect(renderCount, 1);

        // A whole-page run is a different cache entry even on the same page.
        await service.recognizePage(
          bookId: 'b1',
          filePath: 'test.pdf',
          pageNumber: 7,
          mode: OcrScriptMode.latin,
        );
        expect(renderedRegion, isNull);
        expect(renderCount, 2);

        final cachedCrop = await service.recognizeRegion(
          bookId: 'b1',
          filePath: 'test.pdf',
          pageNumber: 7,
          region: region,
          mode: OcrScriptMode.latin,
        );
        expect(cachedCrop, same(cropped));
        expect(renderCount, 2);

        await service.dispose();
      },
    );

    test('invalid region fails without invoking the renderer', () async {
      var renderCount = 0;
      final service = MlKitOcrService(
        platformOverride: TargetPlatform.android,
        isWebOverride: false,
        pageRenderer:
            ({
              required bookId,
              required filePath,
              required pageNumber,
              OcrRegion? region,
            }) async {
              renderCount++;
              return createTempPng();
            },
        recognizerFactory: (script) => _FakeScriptRecognizer(script: script),
      );

      final result = await service.recognizeRegion(
        bookId: 'b1',
        filePath: 'test.pdf',
        pageNumber: 1,
        region: const OcrRegion(rect: Rect.fromLTWH(2, 2, 3, 3)),
      );

      expect(result.status, OcrStatus.failed);
      expect(result.errorMessage, contains('too small'));
      expect(renderCount, 0);
      await service.dispose();
    });
  });
}
