import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pdf_reader/core/utils/app_logger.dart';
import 'package:pdf_reader/features/library/domain/models/reading_progress.dart';
import 'package:pdf_reader/features/library/domain/repositories/book_repository.dart';
import 'package:pdf_reader/features/library/domain/repositories/reading_progress_repository.dart';

import 'pdf_reader_state.dart';

class PdfReaderCubit extends Cubit<PdfReaderState> {
  final IBookRepository bookRepository;
  final IReadingProgressRepository progressRepository;
  Timer? _saveDebounceTimer;
  Timer? _hideControlsTimer;

  PdfReaderCubit({
    required this.bookRepository,
    required this.progressRepository,
  }) : super(PdfReaderInitial());

  void _startHideTimer() {
    _hideControlsTimer?.cancel();
    _hideControlsTimer = Timer(const Duration(seconds: 4), () {
      if (!isClosed && state is PdfReaderLoaded) {
        final current = state as PdfReaderLoaded;
        if (current.showControls) {
          emit(current.copyWith(showControls: false));
        }
      }
    });
  }

  void toggleControls() {
    if (state is PdfReaderLoaded) {
      final current = state as PdfReaderLoaded;
      final next = !current.showControls;
      emit(current.copyWith(showControls: next));
      if (next) {
        _startHideTimer();
      } else {
        _hideControlsTimer?.cancel();
      }
    }
  }

  void showControlsTemporarily() {
    if (state is PdfReaderLoaded) {
      final current = state as PdfReaderLoaded;
      emit(current.copyWith(showControls: true));
      _startHideTimer();
    }
  }

  void setReadingMode(PdfReadingMode mode) {
    if (state is PdfReaderLoaded) {
      final current = state as PdfReaderLoaded;
      emit(current.copyWith(readingMode: mode));
    }
  }

  void toggleScrollDirection() {
    if (state is PdfReaderLoaded) {
      final current = state as PdfReaderLoaded;
      final next = current.scrollDirection == Axis.vertical
          ? Axis.horizontal
          : Axis.vertical;
      emit(current.copyWith(scrollDirection: next));
    }
  }

  void toggleFullScreen() {
    toggleControls();
  }

  Future<void> loadDocument(String bookId) async {
    emit(PdfReaderLoading());
    try {
      final book = await bookRepository.getBookById(bookId);
      if (isClosed) return;
      if (book == null) {
        emit(const PdfReaderError('Book not found in library.'));
        return;
      }

      final file = File(book.filePath);
      final fileExists = await file.exists();
      final fileSize = fileExists ? await file.length() : 0;
      AppLogger.info(
        '[PdfReaderCubit] path="${book.filePath}" exists=$fileExists size=${fileSize}B',
      );

      if (!fileExists || fileSize == 0) {
        if (isClosed) return;
        AppLogger.warning('PDF file missing or empty at ${book.filePath}');
        emit(
          PdfReaderError(
            'The PDF file could not be found at "${book.filePath}". It may have been moved, removed, or is empty.',
            isMissingFile: true,
          ),
        );
        return;
      }

      var progress = await progressRepository.getProgress(bookId);
      if (isClosed) return;
      progress ??= ReadingProgress(
        bookId: bookId,
        lastPage: 1,
        lastReadPercentage: 0.0,
        updatedAt: DateTime.now(),
      );

      await bookRepository.updateLastReadTime(bookId);
      if (isClosed) return;

      final initialPage = progress.lastPage > 0 ? progress.lastPage : 1;
      final total = book.pageCount > 0 ? book.pageCount : 1;

      AppLogger.info(
        '[PdfReaderCubit] Emitting Loaded: page=$initialPage storedTotal=$total',
      );
      emit(
        PdfReaderLoaded(
          book: book,
          progress: progress,
          currentPage: initialPage,
          totalPages: total,
          showControls: true,
          isReady: false,
        ),
      );
      _startHideTimer();
    } catch (e, stack) {
      if (isClosed) return;
      AppLogger.error(
        'Failed to load PDF document $bookId',
        error: e,
        stackTrace: stack,
      );
      emit(PdfReaderError('Failed to open PDF document: $e'));
    }
  }

  void onDocumentLoaded(int totalPages, int initialPage) {
    if (state is PdfReaderLoaded) {
      final current = state as PdfReaderLoaded;
      final effectiveTotal = totalPages > 0 ? totalPages : 1;
      final effectivePage = initialPage > 0 ? initialPage : current.currentPage;
      emit(
        current.copyWith(
          totalPages: effectiveTotal,
          currentPage: effectivePage,
          isReady: true,
        ),
      );
      if (current.book.pageCount != effectiveTotal) {
        bookRepository.updateBookPageCount(current.book.id, effectiveTotal);
      }
    }
  }

  void onDocumentReady(int totalPages) {
    if (state is PdfReaderLoaded) {
      final current = state as PdfReaderLoaded;
      onDocumentLoaded(totalPages, current.currentPage);
    }
  }

  void onPageChanged(int page) {
    if (state is PdfReaderLoaded) {
      final current = state as PdfReaderLoaded;
      if (current.currentPage == page) return;

      final total = current.totalPages > 0 ? current.totalPages : 1;
      final percentage = (page / total).clamp(0.0, 1.0);

      final updatedProgress = current.progress.copyWith(
        lastPage: page,
        lastReadPercentage: percentage,
        updatedAt: DateTime.now(),
      );

      emit(current.copyWith(currentPage: page, progress: updatedProgress));
      _debouncedSaveProgress(current.book.id, page, percentage);
    }
  }

  void _debouncedSaveProgress(String bookId, int page, double percentage) {
    _saveDebounceTimer?.cancel();
    _saveDebounceTimer = Timer(const Duration(milliseconds: 500), () async {
      try {
        await progressRepository.saveProgress(
          bookId: bookId,
          page: page,
          percentage: percentage,
        );
      } catch (e, stack) {
        AppLogger.error(
          'Failed to persist reading progress',
          error: e,
          stackTrace: stack,
        );
      }
    });
  }

  /// Flushes any pending debounced progress save immediately (e.g. on Back).
  Future<void> flushProgress() async {
    final pendingTimer = _saveDebounceTimer;
    _saveDebounceTimer = null;
    if (pendingTimer != null && pendingTimer.isActive) {
      pendingTimer.cancel();
      final current = state;
      if (current is PdfReaderLoaded) {
        try {
          await progressRepository.saveProgress(
            bookId: current.book.id,
            page: current.currentPage,
            percentage: current.progress.lastReadPercentage,
          );
        } catch (_) {}
      }
    }
  }

  @override
  Future<void> close() async {
    _hideControlsTimer?.cancel();
    await flushProgress();
    return super.close();
  }
}
