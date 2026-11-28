import 'package:equatable/equatable.dart';
import 'package:pdf_reader/features/text_selection/domain/models/extracted_text_passage.dart';

abstract class TextSelectionState extends Equatable {
  const TextSelectionState();

  @override
  List<Object?> get props => [];
}

class TextSelectionInitial extends TextSelectionState {
  const TextSelectionInitial();
}

class TextSelectionLoading extends TextSelectionState {
  final String message;
  final int? pageNumber;
  final bool isOcr;

  const TextSelectionLoading({
    this.message = 'Extracting passage...',
    this.pageNumber,
    this.isOcr = false,
  });

  @override
  List<Object?> get props => [message, pageNumber, isOcr];
}

class TextSelectionEmpty extends TextSelectionState {
  final String bookId;
  final String filePath;
  final int pageNumber;
  final bool isOcr;
  final String message;

  const TextSelectionEmpty({
    required this.bookId,
    required this.filePath,
    required this.pageNumber,
    required this.isOcr,
    this.message = 'No text was found on this page',
  });

  @override
  List<Object?> get props => [bookId, filePath, pageNumber, isOcr, message];
}

class TextSelectionSuccess extends TextSelectionState {
  final ExtractedTextPassage passage;
  final bool isUserEdited;
  final int revision;
  final bool editMode;
  final bool contextExpanded;
  final bool canUndo;

  const TextSelectionSuccess({
    required this.passage,
    this.isUserEdited = false,
    this.revision = 0,
    this.editMode = false,
    this.contextExpanded = false,
    this.canUndo = false,
  });

  TextSelectionSuccess copyWith({
    ExtractedTextPassage? passage,
    bool? isUserEdited,
    int? revision,
    bool? editMode,
    bool? contextExpanded,
    bool? canUndo,
  }) {
    return TextSelectionSuccess(
      passage: passage ?? this.passage,
      isUserEdited: isUserEdited ?? this.isUserEdited,
      revision: revision ?? this.revision,
      editMode: editMode ?? this.editMode,
      contextExpanded: contextExpanded ?? this.contextExpanded,
      canUndo: canUndo ?? this.canUndo,
    );
  }

  @override
  List<Object?> get props => [
    passage,
    isUserEdited,
    revision,
    editMode,
    contextExpanded,
    canUndo,
  ];
}

class TextSelectionError extends TextSelectionState {
  final String message;
  final bool isUnsupportedPlatform;
  final String? bookId;
  final String? filePath;
  final int? pageNumber;
  final bool isOcr;

  const TextSelectionError(
    this.message, {
    this.isUnsupportedPlatform = false,
    this.bookId,
    this.filePath,
    this.pageNumber,
    this.isOcr = false,
  });

  @override
  List<Object?> get props => [
    message,
    isUnsupportedPlatform,
    bookId,
    filePath,
    pageNumber,
    isOcr,
  ];
}
