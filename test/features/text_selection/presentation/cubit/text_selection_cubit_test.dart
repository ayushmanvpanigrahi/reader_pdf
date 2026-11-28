import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_page_result.dart';
import 'package:pdf_reader/features/text_selection/domain/models/extracted_text_passage.dart';
import 'package:pdf_reader/features/text_selection/domain/services/text_extraction_service.dart';
import 'package:pdf_reader/features/text_selection/presentation/cubit/text_selection_cubit.dart';
import 'package:pdf_reader/features/text_selection/presentation/cubit/text_selection_state.dart';

class _FakeExtractionService implements ITextExtractionService {
  Future<ExtractedTextPassage> Function()? onOcr;
  Future<ExtractedTextPassage> Function(String raw)? onSelection;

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
}
