import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:pdf_reader/core/utils/app_logger.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_capabilities.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_page_result.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_region.dart';
import 'package:pdf_reader/features/text_selection/domain/models/extracted_text_passage.dart';
import 'package:pdf_reader/features/text_selection/domain/services/text_extraction_service.dart';
import 'package:pdf_reader/features/text_selection/domain/text_transforms.dart';

import 'text_selection_state.dart';

class TextSelectionCubit extends Cubit<TextSelectionState> {
  static const int maxUndoDepth = 20;
  static const String preferredModeKey = 'ocr_preferred_script_mode';

  final ITextExtractionService extractionService;
  final SharedPreferences? prefs;
  int _activeOpId = 0;
  int _revision = 0;
  // Guide §13 default: Auto (Latin + Devanagari where available).
  OcrScriptMode _selectedOcrMode = OcrScriptMode.auto;
  final List<String> _undoStack = <String>[];
  ({String bookId, String filePath, int pageNumber})? _lastRequest;
  ({String bookId, String filePath, int pageNumber, OcrRegion region})?
  _lastRegionRequest;
  CancelToken? _activeEnhancedCancelToken;
  ({
    String bookId,
    String filePath,
    int pageNumber,
    OcrRegion? region,
    String providerId,
    String modelId,
  })?
  _lastEnhancedRequest;

  TextSelectionCubit({required this.extractionService, this.prefs})
    : super(const TextSelectionInitial()) {
    final stored = prefs?.getString(preferredModeKey);
    if (stored != null) {
      for (final mode in OcrScriptMode.values) {
        if (mode.name == stored && mode != OcrScriptMode.enhancedCloud) {
          _selectedOcrMode = mode;
          break;
        }
      }
    }
  }

  OcrScriptMode get selectedOcrMode => _selectedOcrMode;

  bool get canRescan =>
      (_lastRequest != null || _lastRegionRequest != null) &&
      state is! TextSelectionLoading;

  void setOcrMode(OcrScriptMode mode) {
    if (mode == OcrScriptMode.enhancedCloud) return;
    _selectedOcrMode = mode;
    final storage = prefs;
    if (storage != null) {
      unawaited(storage.setString(preferredModeKey, mode.name));
    }
  }

  /// Single source of truth for the passage text currently held by the cubit.
  String get currentPassageText {
    final current = state;
    if (current is TextSelectionSuccess) {
      return current.passage.selectedText;
    }
    return '';
  }

  /// Previous on-device result kept for side-by-side comparison after OCR-6.
  String? get previousPassageText =>
      _undoStack.isEmpty ? null : _undoStack.last;

  ({String providerId, String modelId, OcrRegion? region})?
  get lastEnhancedRequest {
    final request = _lastEnhancedRequest;
    if (request == null) return null;
    return (
      providerId: request.providerId,
      modelId: request.modelId,
      region: request.region,
    );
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
    _lastRequest = (bookId: bookId, filePath: filePath, pageNumber: pageNumber);
    _lastRegionRequest = null;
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

  String _ocrModeLabel(OcrScriptMode mode) => switch (mode) {
    OcrScriptMode.auto => 'Hindi and English',
    OcrScriptMode.latin => 'English',
    OcrScriptMode.devanagari => 'Devanagari',
    OcrScriptMode.enhancedCloud => 'Enhanced OCR',
  };

  String _ocrLoadingMessage(OcrScriptMode mode, int pageNumber) =>
      'Recognizing ${_ocrModeLabel(mode)} on page $pageNumber…';

  String _ocrEmptyMessage(OcrScriptMode mode, int pageNumber) =>
      'No readable ${_ocrModeLabel(mode)} text was found on page $pageNumber.';

  Future<void> runOcr({
    required String bookId,
    required String filePath,
    required int pageNumber,
    OcrScript script = OcrScript.latin,
    OcrScriptMode? mode,
    bool preservePrevious = false,
  }) async {
    final opId = ++_activeOpId;
    final effectiveMode =
        mode ??
        (script == OcrScript.devanagari
            ? OcrScriptMode.devanagari
            : _selectedOcrMode);
    _selectedOcrMode = effectiveMode;
    _lastRequest = (bookId: bookId, filePath: filePath, pageNumber: pageNumber);
    _lastRegionRequest = null;
    emit(
      TextSelectionLoading(
        message: _ocrLoadingMessage(effectiveMode, pageNumber),
        pageNumber: pageNumber,
        isOcr: true,
        ocrMode: effectiveMode,
      ),
    );
    try {
      final passage = await extractionService.extractViaOcr(
        bookId: bookId,
        filePath: filePath,
        pageNumber: pageNumber,
        script: script,
        mode: effectiveMode,
      );
      if (isClosed || opId != _activeOpId) return;

      if (!preservePrevious) _undoStack.clear();
      final canUndo = _undoStack.isNotEmpty;
      if (passage.failureMessage != null) {
        emit(
          TextSelectionError(
            passage.failureMessage!,
            isUnsupportedPlatform: passage.isUnsupported,
            bookId: bookId,
            filePath: filePath,
            pageNumber: pageNumber,
            isOcr: true,
            ocrMode: effectiveMode,
            notes: passage.notes,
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
            message: _ocrEmptyMessage(effectiveMode, pageNumber),
            ocrMode: effectiveMode,
            notes: passage.notes,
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
          canUndo: canUndo,
          ocrMode: passage.ocrMode,
          detectedLanguages: passage.detectedLanguages,
          notes: passage.notes,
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
          ocrMode: effectiveMode,
        ),
      );
    }
  }

  /// Runs OCR on a user-selected page area (OCR-5).
  Future<void> runRegionOcr({
    required String bookId,
    required String filePath,
    required int pageNumber,
    required OcrRegion region,
    OcrScriptMode? mode,
    bool preservePrevious = false,
  }) async {
    final opId = ++_activeOpId;
    final effectiveMode = mode ?? _selectedOcrMode;
    _selectedOcrMode = effectiveMode;
    _lastRegionRequest = (
      bookId: bookId,
      filePath: filePath,
      pageNumber: pageNumber,
      region: region,
    );
    _lastRequest = null;
    emit(
      TextSelectionLoading(
        message:
            'Recognizing ${_ocrModeLabel(effectiveMode)} in the selected '
            'area on page $pageNumber…',
        pageNumber: pageNumber,
        isOcr: true,
        ocrMode: effectiveMode,
      ),
    );
    try {
      final passage = await extractionService.extractFromRegion(
        bookId: bookId,
        filePath: filePath,
        pageNumber: pageNumber,
        region: region,
        mode: effectiveMode,
      );
      if (isClosed || opId != _activeOpId) return;

      if (!preservePrevious) _undoStack.clear();
      final canUndo = _undoStack.isNotEmpty;
      if (passage.failureMessage != null) {
        emit(
          TextSelectionError(
            passage.failureMessage!,
            isUnsupportedPlatform: passage.isUnsupported,
            bookId: bookId,
            filePath: filePath,
            pageNumber: pageNumber,
            isOcr: true,
            ocrMode: effectiveMode,
            notes: passage.notes,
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
            message: 'No readable text was found in the selected area.',
            ocrMode: effectiveMode,
            notes: passage.notes,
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
          canUndo: canUndo,
          ocrMode: passage.ocrMode,
          detectedLanguages: passage.detectedLanguages,
          notes: passage.notes,
        ),
      );
    } catch (e, stack) {
      if (isClosed || opId != _activeOpId) return;
      AppLogger.error(
        'Area OCR processing failed',
        error: e,
        stackTrace: stack,
      );
      emit(
        TextSelectionError(
          'Area OCR failed. Please try again.',
          bookId: bookId,
          filePath: filePath,
          pageNumber: pageNumber,
          isOcr: true,
          ocrMode: effectiveMode,
        ),
      );
    }
  }

  /// Runs opt-in cloud OCR on a prepared PNG (OCR-6).
  ///
  /// Consent and image rendering happen in the reader screen. The previous
  /// on-device result is kept on the undo stack so the user can compare.
  Future<void> runEnhancedOcr({
    required String bookId,
    required String filePath,
    required int pageNumber,
    required Uint8List imagePng,
    required String providerId,
    required String modelId,
    OcrRegion? region,
    CancelToken? cancelToken,
  }) async {
    final opId = ++_activeOpId;
    _activeEnhancedCancelToken = cancelToken;
    final current = state;
    if (current is TextSelectionSuccess &&
        current.passage.selectedText.trim().isNotEmpty) {
      _pushUndo(current.passage.selectedText);
    }
    _lastEnhancedRequest = (
      bookId: bookId,
      filePath: filePath,
      pageNumber: pageNumber,
      region: region,
      providerId: providerId,
      modelId: modelId,
    );
    _lastRequest = (bookId: bookId, filePath: filePath, pageNumber: pageNumber);
    _lastRegionRequest = region == null
        ? null
        : (
            bookId: bookId,
            filePath: filePath,
            pageNumber: pageNumber,
            region: region,
          );

    emit(
      TextSelectionLoading(
        message: 'Transcribing with $modelId in the cloud…',
        pageNumber: pageNumber,
        isOcr: true,
        ocrMode: OcrScriptMode.enhancedCloud,
      ),
    );
    try {
      final passage = await extractionService.extractViaEnhancedOcr(
        bookId: bookId,
        pageNumber: pageNumber,
        imagePng: imagePng,
        providerId: providerId,
        modelId: modelId,
        region: region,
        cancelToken: cancelToken,
      );
      if (isClosed || opId != _activeOpId) return;

      final canUndo = _undoStack.isNotEmpty;
      if (passage.failureMessage != null) {
        emit(
          TextSelectionError(
            passage.failureMessage!,
            isUnsupportedPlatform: passage.isUnsupported,
            bookId: bookId,
            filePath: filePath,
            pageNumber: pageNumber,
            isOcr: true,
            ocrMode: OcrScriptMode.enhancedCloud,
            notes: passage.notes,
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
            message: 'The vision provider returned no readable text.',
            ocrMode: OcrScriptMode.enhancedCloud,
            notes: passage.notes,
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
          canUndo: canUndo,
          ocrMode: passage.ocrMode,
          detectedLanguages: passage.detectedLanguages,
          notes: passage.notes,
        ),
      );
    } catch (e, stack) {
      if (isClosed || opId != _activeOpId) return;
      AppLogger.error('Enhanced OCR failed', error: e, stackTrace: stack);
      emit(
        TextSelectionError(
          'Enhanced OCR failed. Please try again.',
          bookId: bookId,
          filePath: filePath,
          pageNumber: pageNumber,
          isOcr: true,
          ocrMode: OcrScriptMode.enhancedCloud,
        ),
      );
    } finally {
      if (opId == _activeOpId) _activeEnhancedCancelToken = null;
    }
  }

  /// Re-runs OCR on the last page or selected area with the current language.
  /// The previous passage is pushed to the undo stack when available.
  Future<void> rescanOcr({OcrScriptMode? mode}) async {
    final current = state;
    // Enhanced OCR re-consent is UI-driven; never silently downgrade to
    // on-device OCR when the visible result came from the cloud.
    if (current is TextSelectionSuccess &&
        current.passage.ocrMode == OcrScriptMode.enhancedCloud) {
      return;
    }
    if (current is TextSelectionSuccess &&
        current.passage.selectedText.trim().isNotEmpty) {
      _pushUndo(current.passage.selectedText);
    }

    final regionRequest = _lastRegionRequest;
    if (regionRequest != null) {
      await runRegionOcr(
        bookId: regionRequest.bookId,
        filePath: regionRequest.filePath,
        pageNumber: regionRequest.pageNumber,
        region: regionRequest.region,
        mode: mode ?? _selectedOcrMode,
        preservePrevious: true,
      );
      return;
    }

    final request = _lastRequest;
    if (request == null) return;
    await runOcr(
      bookId: request.bookId,
      filePath: request.filePath,
      pageNumber: request.pageNumber,
      mode: mode ?? _selectedOcrMode,
      preservePrevious: true,
    );
  }

  /// Cancels any in-flight selection/OCR work so late results are ignored.
  void cancelActiveOperation({
    String bookId = '',
    String filePath = '',
    int pageNumber = 1,
    bool isOcr = true,
  }) {
    _activeOpId++;
    final token = _activeEnhancedCancelToken;
    _activeEnhancedCancelToken = null;
    if (token != null && !token.isCancelled) token.cancel();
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

  /// Explicit, undoable cleanup of line-end danda confusions (OCR-3).
  void cleanupDevanagariPunctuation() {
    final current = state;
    if (current is! TextSelectionSuccess) return;
    final original = current.passage.selectedText;
    if (original.isEmpty) return;
    final cleaned = cleanDevanagariPunctuation(original);
    if (cleaned == original) return;
    _pushUndo(original);
    emit(
      current.copyWith(
        passage: current.passage.copyWith(selectedText: cleaned),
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
    final token = _activeEnhancedCancelToken;
    _activeEnhancedCancelToken = null;
    if (token != null && !token.isCancelled) token.cancel();
    _undoStack.clear();
    _lastRequest = null;
    _lastRegionRequest = null;
    _lastEnhancedRequest = null;
    emit(const TextSelectionInitial());
  }

  @override
  Future<void> close() {
    final token = _activeEnhancedCancelToken;
    _activeEnhancedCancelToken = null;
    if (token != null && !token.isCancelled) token.cancel();
    return super.close();
  }
}
