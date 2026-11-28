import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pdf_reader/core/utils/app_logger.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_page_result.dart';
import 'package:pdf_reader/features/text_selection/domain/models/extracted_text_passage.dart';
import 'package:pdf_reader/features/text_selection/domain/services/text_extraction_service.dart';
import 'package:pdf_reader/features/text_selection/domain/text_transforms.dart';

import 'text_selection_state.dart';

class TextSelectionCubit extends Cubit<TextSelectionState> {
  static const int maxUndoDepth = 20;

  final ITextExtractionService extractionService;
  int _activeOpId = 0;
  int _revision = 0;
  final List<String> _undoStack = <String>[];

  TextSelectionCubit({required this.extractionService})
    : super(const TextSelectionInitial());

  /// Single source of truth for the passage text currently held by the cubit.
  String get currentPassageText {
    final current = state;
    if (current is TextSelectionSuccess) {
      return current.passage.selectedText;
    }
    return '';
  }

  void _pushUndo(String previousText) {
    _undoStack.add(previousText);
    if (_undoStack.length > maxUndoDepth) {
      _undoStack.removeAt(0);
    }
  }

  Future<void> processSelection({
    required String bookId,
    required String filePath,
    required int pageNumber,
    required String rawSelectedText,
  }) async {
    final opId = ++_activeOpId;
    emit(
      TextSelectionLoading(
        message: 'Extracting passage from page $pageNumber…',
        pageNumber: pageNumber,
        isOcr: false,
      ),
    );
    try {
      final passage = await extractionService.extractFromSelection(
        bookId: bookId,
        filePath: filePath,
        pageNumber: pageNumber,
        rawSelectedText: rawSelectedText,
      );
      if (isClosed || opId != _activeOpId) return;

      _undoStack.clear();
      if (passage.failureMessage != null) {
        emit(
          TextSelectionError(
            passage.failureMessage!,
            isUnsupportedPlatform: passage.isUnsupported,
            bookId: bookId,
            filePath: filePath,
            pageNumber: pageNumber,
            isOcr: passage.isOcr,
          ),
        );
        return;
      }

      if (passage.selectedText.trim().isEmpty) {
        emit(
          TextSelectionEmpty(
            bookId: bookId,
            filePath: filePath,
            pageNumber: pageNumber,
            isOcr: passage.isOcr,
          ),
        );
        return;
      }

      emit(
        TextSelectionSuccess(
          passage: passage,
          revision: ++_revision,
          editMode: false,
          contextExpanded: false,
          canUndo: false,
        ),
      );
    } catch (e, stack) {
      if (isClosed || opId != _activeOpId) return;
      AppLogger.error(
        'Failed to extract passage from selection',
        error: e,
        stackTrace: stack,
      );
      emit(
        TextSelectionError(
          'Failed to extract selected text.',
          bookId: bookId,
          filePath: filePath,
          pageNumber: pageNumber,
          isOcr: false,
        ),
      );
    }
  }

  Future<void> runOcr({
    required String bookId,
    required String filePath,
    required int pageNumber,
    OcrScript script = OcrScript.latin,
  }) async {
    final opId = ++_activeOpId;
    emit(
      TextSelectionLoading(
        message: 'Recognizing text on page $pageNumber…',
        pageNumber: pageNumber,
        isOcr: true,
      ),
    );
    try {
      final passage = await extractionService.extractViaOcr(
        bookId: bookId,
        filePath: filePath,
        pageNumber: pageNumber,
        script: script,
      );
      if (isClosed || opId != _activeOpId) return;

      _undoStack.clear();
      if (passage.failureMessage != null) {
        emit(
          TextSelectionError(
            passage.failureMessage!,
            isUnsupportedPlatform: passage.isUnsupported,
            bookId: bookId,
            filePath: filePath,
            pageNumber: pageNumber,
            isOcr: true,
          ),
        );
        return;
      }

      if (passage.selectedText.trim().isEmpty) {
        emit(
          TextSelectionEmpty(
            bookId: bookId,
            filePath: filePath,
            pageNumber: pageNumber,
            isOcr: true,
          ),
        );
        return;
      }

      emit(
        TextSelectionSuccess(
          passage: passage,
          revision: ++_revision,
          editMode: false,
          contextExpanded: false,
          canUndo: false,
        ),
      );
    } catch (e, stack) {
      if (isClosed || opId != _activeOpId) return;
      AppLogger.error('OCR processing failed', error: e, stackTrace: stack);
      emit(
        TextSelectionError(
          'OCR extraction failed. Please try again.',
          bookId: bookId,
          filePath: filePath,
          pageNumber: pageNumber,
          isOcr: true,
        ),
      );
    }
  }

  /// Cancels any in-flight selection/OCR work so late results are ignored.
  void cancelActiveOperation({
    String bookId = '',
    String filePath = '',
    int pageNumber = 1,
    bool isOcr = true,
  }) {
    _activeOpId++;
    if (isClosed) return;
    emit(
      TextSelectionEmpty(
        bookId: bookId,
        filePath: filePath,
        pageNumber: pageNumber,
        isOcr: isOcr,
        message: 'Text recognition was cancelled.',
      ),
    );
  }

  /// Enters manual entry mode from an empty or error state.
  void enterManualEntry({
    required String bookId,
    required int pageNumber,
    bool isOcr = false,
  }) {
    _undoStack.clear();
    emit(
      TextSelectionSuccess(
        passage: ExtractedTextPassage(
          selectedText: '',
          pageNumber: pageNumber,
          bookId: bookId,
          isOcr: isOcr,
          isUncertain: false,
        ),
        isUserEdited: true,
        revision: ++_revision,
        editMode: true,
        contextExpanded: false,
        canUndo: false,
      ),
    );
  }

  /// Records user typing without bumping [TextSelectionSuccess.revision].
  void updateText(String newText) {
    final current = state;
    if (current is! TextSelectionSuccess) return;
    if (current.passage.selectedText == newText) return;
    emit(
      current.copyWith(
        passage: current.passage.copyWith(selectedText: newText),
        isUserEdited: true,
      ),
    );
  }

  void setEditMode(bool enabled) {
    final current = state;
    if (current is! TextSelectionSuccess || current.editMode == enabled) return;
    emit(current.copyWith(editMode: enabled));
  }

  void toggleContext() {
    final current = state;
    if (current is! TextSelectionSuccess) return;
    emit(current.copyWith(contextExpanded: !current.contextExpanded));
  }

  /// Joins line breaks into a single line (on [selectionStart]..[selectionEnd]
  /// if valid and non-collapsed, otherwise on the entire passage).
  void convertToSingleLine({
    int? selectionStart,
    int? selectionEnd,
    bool joinHyphenated = false,
  }) {
    final current = state;
    if (current is! TextSelectionSuccess) return;
    final original = current.passage.selectedText;
    if (original.isEmpty) return;

    final String nextText;
    if (selectionStart != null &&
        selectionEnd != null &&
        selectionStart >= 0 &&
        selectionEnd > selectionStart &&
        selectionEnd <= original.length) {
      final slice = original.substring(selectionStart, selectionEnd);
      final convertedSlice = toSingleLine(
        slice,
        joinHyphenated: joinHyphenated,
      );
      nextText = original.replaceRange(
        selectionStart,
        selectionEnd,
        convertedSlice,
      );
    } else {
      nextText = toSingleLine(original, joinHyphenated: joinHyphenated);
    }

    if (nextText == original) return;
    _pushUndo(original);
    emit(
      current.copyWith(
        passage: current.passage.copyWith(selectedText: nextText),
        isUserEdited: true,
        canUndo: _undoStack.isNotEmpty,
        revision: ++_revision,
      ),
    );
  }

  /// Replaces the passage with text selected from the surrounding context.
  void setPassageFromContext(String selected) {
    final current = state;
    if (current is! TextSelectionSuccess) return;
    final cleaned = selected.trim();
    if (cleaned.isEmpty || cleaned == current.passage.selectedText) return;

    _pushUndo(current.passage.selectedText);
    emit(
      current.copyWith(
        passage: current.passage.copyWith(selectedText: cleaned),
        isUserEdited: true,
        canUndo: _undoStack.isNotEmpty,
        revision: ++_revision,
      ),
    );
  }

  /// Restores the previous passage text before the last programmatic edit.
  void undo() {
    final current = state;
    if (current is! TextSelectionSuccess || _undoStack.isEmpty) return;
    final previous = _undoStack.removeLast();
    emit(
      current.copyWith(
        passage: current.passage.copyWith(selectedText: previous),
        isUserEdited: true,
        canUndo: _undoStack.isNotEmpty,
        revision: ++_revision,
      ),
    );
  }

  void reset() {
    _activeOpId++;
    _undoStack.clear();
    emit(const TextSelectionInitial());
  }
}
