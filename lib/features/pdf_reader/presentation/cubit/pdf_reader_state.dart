import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf_reader/features/library/domain/models/book.dart';
import 'package:pdf_reader/features/library/domain/models/reading_progress.dart';

enum PdfReadingMode { standard, sepia, nightComfort, oledDark }

abstract class PdfReaderState extends Equatable {
  const PdfReaderState();

  @override
  List<Object?> get props => [];
}

class PdfReaderInitial extends PdfReaderState {}

class PdfReaderLoading extends PdfReaderState {}

class PdfReaderLoaded extends PdfReaderState {
  final Book book;
  final ReadingProgress progress;
  final int currentPage;
  final int totalPages;
  final bool showControls;
  final PdfReadingMode readingMode;
  final Axis scrollDirection;
  final bool isReady;
  final String? errorMessage;

  const PdfReaderLoaded({
    required this.book,
    required this.progress,
    required this.currentPage,
    this.totalPages = 1,
    this.showControls = true,
    this.readingMode = PdfReadingMode.standard,
    this.scrollDirection = Axis.vertical,
    this.isReady = false,
    this.errorMessage,
  });

  bool get isFullScreen => !showControls;
  double get readProgress =>
      totalPages > 0 ? (currentPage / totalPages).clamp(0.0, 1.0) : 0.0;

  PdfReaderLoaded copyWith({
    Book? book,
    ReadingProgress? progress,
    int? currentPage,
    int? totalPages,
    bool? showControls,
    bool? isFullScreen,
    PdfReadingMode? readingMode,
    Axis? scrollDirection,
    bool? isReady,
    String? errorMessage,
  }) {
    return PdfReaderLoaded(
      book: book ?? this.book,
      progress: progress ?? this.progress,
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
      showControls:
          showControls ??
          (isFullScreen != null ? !isFullScreen : this.showControls),
      readingMode: readingMode ?? this.readingMode,
      scrollDirection: scrollDirection ?? this.scrollDirection,
      isReady: isReady ?? this.isReady,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    book,
    progress,
    currentPage,
    totalPages,
    showControls,
    readingMode,
    scrollDirection,
    isReady,
    errorMessage,
  ];
}

class PdfReaderError extends PdfReaderState {
  final String message;
  final bool isMissingFile;

  const PdfReaderError(this.message, {this.isMissingFile = false});

  @override
  List<Object?> get props => [message, isMissingFile];
}
