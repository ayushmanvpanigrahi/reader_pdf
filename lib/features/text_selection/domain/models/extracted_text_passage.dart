import 'package:equatable/equatable.dart';

class ExtractedTextPassage extends Equatable {
  final String selectedText;
  final String? surroundingContext;
  final int pageNumber;
  final String bookId;
  final bool isOcr;
  final bool isUncertain;
  final String? failureMessage;
  final bool isUnsupported;

  const ExtractedTextPassage({
    required this.selectedText,
    this.surroundingContext,
    required this.pageNumber,
    required this.bookId,
    this.isOcr = false,
    this.isUncertain = false,
    this.failureMessage,
    this.isUnsupported = false,
  });

  ExtractedTextPassage copyWith({
    String? selectedText,
    String? surroundingContext,
    int? pageNumber,
    String? bookId,
    bool? isOcr,
    bool? isUncertain,
    String? failureMessage,
    bool? isUnsupported,
  }) {
    return ExtractedTextPassage(
      selectedText: selectedText ?? this.selectedText,
      surroundingContext: surroundingContext ?? this.surroundingContext,
      pageNumber: pageNumber ?? this.pageNumber,
      bookId: bookId ?? this.bookId,
      isOcr: isOcr ?? this.isOcr,
      isUncertain: isUncertain ?? this.isUncertain,
      failureMessage: failureMessage ?? this.failureMessage,
      isUnsupported: isUnsupported ?? this.isUnsupported,
    );
  }

  @override
  List<Object?> get props => [
    selectedText,
    surroundingContext,
    pageNumber,
    bookId,
    isOcr,
    isUncertain,
    failureMessage,
    isUnsupported,
  ];
}
