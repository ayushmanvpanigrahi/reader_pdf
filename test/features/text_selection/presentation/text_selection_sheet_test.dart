import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf_reader/core/design_system/design_system.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_capabilities.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_page_result.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_region.dart';
import 'package:pdf_reader/features/text_selection/domain/clipboard_port.dart';
import 'package:pdf_reader/features/text_selection/domain/models/extracted_text_passage.dart';
import 'package:pdf_reader/features/text_selection/domain/models/native_text_assessment.dart';
import 'package:pdf_reader/features/text_selection/domain/native_text_quality.dart';
import 'package:pdf_reader/features/text_selection/domain/services/text_extraction_service.dart';
import 'package:pdf_reader/features/text_selection/presentation/cubit/text_selection_cubit.dart';
import 'package:pdf_reader/features/text_selection/presentation/widgets/context_viewer.dart';
import 'package:pdf_reader/features/text_selection/presentation/widgets/text_selection_sheet.dart';

class _FakeClipboard implements ClipboardPort {
  String? lastCopied;

  @override
  Future<void> setText(String text) async {
    lastCopied = text;
  }
}

class _FakeExtractionService implements ITextExtractionService {
  _FakeExtractionService(this.passage);

  final ExtractedTextPassage passage;

  @override
  Future<ExtractedTextPassage> extractFromSelection({
    required String bookId,
    required String filePath,
    required int pageNumber,
    required String rawSelectedText,
  }) async => passage;

  @override
  Future<ExtractedTextPassage> extractViaOcr({
    required String bookId,
    required String filePath,
    required int pageNumber,
    OcrScript script = OcrScript.latin,
    OcrScriptMode? mode,
  }) async => passage;

  @override
  Future<ExtractedTextPassage> extractFromRegion({
    required String bookId,
    required String filePath,
    required int pageNumber,
    required OcrRegion region,
    OcrScript script = OcrScript.latin,
    OcrScriptMode? mode,
  }) async => passage;

  @override
  Future<ExtractedTextPassage> extractViaEnhancedOcr({
    required String bookId,
    required int pageNumber,
    required Uint8List imagePng,
    required String providerId,
    required String modelId,
    OcrRegion? region,
    CancelToken? cancelToken,
  }) async => passage;

  @override
  Future<NativeTextAssessment> assessPageText({
    required String filePath,
    required int pageNumber,
  }) async => NativeTextAssessment(
    quality: TextQuality.ok,
    reason: null,
    text: 'Full page context around ${passage.selectedText}',
  );

  @override
  String? extractSurroundingContext({
    required String fullPageText,
    required String selectedText,
    int maxContextChars = 350,
  }) => fullPageText;
}

Widget _app({
  required Size size,
  required TextSelectionCubit cubit,
  required ClipboardPort clipboard,
  double textScale = 1.0,
  double viewInsetsBottom = 0,
}) {
  return MaterialApp(
    theme: buildFolioTheme(lightColorScheme),
    home: MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
        viewInsets: EdgeInsets.only(bottom: viewInsetsBottom),
      ),
      child: Scaffold(
        body: TextSelectionSheet(cubit: cubit, clipboard: clipboard),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'sheet renders without overflow across sizes, scales, keyboard, and long content',
    (tester) async {
      final longPassage = 'Line one\nLine two\n' * 350;
      final longContext = 'Context paragraph sentence. ' * 250;
      final cubit = TextSelectionCubit(
        extractionService: _FakeExtractionService(
          ExtractedTextPassage(
            selectedText: longPassage,
            surroundingContext: longContext,
            pageNumber: 5,
            bookId: 'b1',
            isOcr: true,
          ),
        ),
      );
      await cubit.runOcr(bookId: 'b1', filePath: 'a.pdf', pageNumber: 5);
      cubit.toggleContext();

      final clipboard = _FakeClipboard();
      final sizes = <Size>[
        const Size(320, 568),
        const Size(360, 640),
        const Size(393, 851),
        const Size(600, 960),
        const Size(851, 393),
      ];

      for (final size in sizes) {
        await tester.binding.setSurfaceSize(size);
        for (final scale in <double>[1.0, 1.5, 2.0]) {
          await tester.pumpWidget(
            _app(
              size: size,
              cubit: cubit,
              clipboard: clipboard,
              textScale: scale,
              viewInsetsBottom: size.height > 500 ? 300 : 120,
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(find.text('Explain with AI'), findsOneWidget);
        }
      }

      await tester.binding.setSurfaceSize(null);
      await cubit.close();
    },
  );

  testWidgets(
    'OCR fills field, Copy writes to ClipboardPort, and Undo restores single-line conversion',
    (tester) async {
      final cubit = TextSelectionCubit(
        extractionService: _FakeExtractionService(
          const ExtractedTextPassage(
            selectedText: 'First line\nSecond line',
            surroundingContext: 'Surrounding selectable context text.',
            pageNumber: 1,
            bookId: 'b1',
            isOcr: true,
          ),
        ),
      );
      final clipboard = _FakeClipboard();

      await tester.pumpWidget(
        _app(size: const Size(393, 851), cubit: cubit, clipboard: clipboard),
      );

      await cubit.runOcr(bookId: 'b1', filePath: 'a.pdf', pageNumber: 1);
      await tester.pump();

      // View mode shows extracted text; Copy writes it to fake clipboard.
      expect(find.text('First line\nSecond line'), findsOneWidget);
      await tester.tap(find.byTooltip('Copy passage'));
      await tester.pump();
      expect(clipboard.lastCopied, 'First line\nSecond line');

      // Expand context and verify SelectionArea is present.
      await tester.tap(find.text('Surrounding Context'));
      await tester.pump();
      expect(find.byType(SelectionArea), findsOneWidget);

      // Convert to single line, then Undo.
      await tester.tap(find.byTooltip('Convert to single line'));
      await tester.pump();
      expect(cubit.currentPassageText, 'First line Second line');
      expect(find.text('Undo'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pump();
      expect(cubit.currentPassageText, 'First line\nSecond line');

      // Drain the 1.5s inline copy feedback timer before teardown.
      await tester.pump(const Duration(seconds: 2));
      await cubit.close();
    },
  );

  testWidgets('ContextViewerDialog copies all text and closes cleanly', (
    tester,
  ) async {
    final clipboard = _FakeClipboard();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFolioTheme(lightColorScheme),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showContextViewer(
                context,
                pageNumber: 19,
                contextText: 'Full context of page 19.',
                clipboard: clipboard,
                onUseAsPassage: (_) {},
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Surrounding context · Page 19'), findsOneWidget);
    expect(find.byType(SelectionArea), findsOneWidget);

    await tester.tap(find.text('Copy All'));
    await tester.pump();
    expect(clipboard.lastCopied, 'Full context of page 19.');

    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
