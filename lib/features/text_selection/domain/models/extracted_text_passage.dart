import 'package:equatable/equatable.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_capabilities.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_region.dart';

class ExtractedTextPassage extends Equatable {
  final String selectedText;
  final String? surroundingContext;
  final int pageNumber;
  final String bookId;
  final bool isOcr;
  final bool isUncertain;
  final String? failureMessage;
  final bool isUnsupported;
  final OcrScriptMode ocrMode;
  final Set<String> detectedLanguages;
  final List<String> notes;

  /// Set when the passage came from a cropped OCR run (OCR-5).
  final OcrRegion? region;

  /// Cloud OCR only: provider/model that actually answered (OCR-6).
  final String? providerId;
  final String? modelId;

  const ExtractedTextPassage({
    required this.selectedText,
    this.surroundingContext,
    required this.pageNumber,
    required this.bookId,
    this.isOcr = false,
    this.isUncertain = false,
    this.failureMessage,
    this.isUnsupported = false,
    this.ocrMode = OcrScriptMode.latin,
    this.detectedLanguages = const <String>{},
    this.notes = const <String>[],
    this.region,
    this.providerId,
    this.modelId,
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
    OcrScriptMode? ocrMode,
    Set<String>? detectedLanguages,
    List<String>? notes,
    OcrRegion? region,
    String? providerId,
    String? modelId,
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
      ocrMode: ocrMode ?? this.ocrMode,
      detectedLanguages: detectedLanguages ?? this.detectedLanguages,
      notes: notes ?? this.notes,
      region: region ?? this.region,
      providerId: providerId ?? this.providerId,
      modelId: modelId ?? this.modelId,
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
    ocrMode,
    detectedLanguages,
    notes,
    region?.cacheKey,
    providerId,
    modelId,
  ];
}
