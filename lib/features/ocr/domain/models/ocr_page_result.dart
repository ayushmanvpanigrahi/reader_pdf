import 'dart:ui';

import 'package:equatable/equatable.dart';

import 'ocr_capabilities.dart';
import 'ocr_region.dart';

enum OcrScript { latin, devanagari, chinese, japanese, korean }

enum OcrSource { nativeText, ocr }

enum OcrStatus { success, empty, uncertain, unsupported, failed, cancelled }

class OcrBlock extends Equatable {
  final String text;
  final List<String> lines;

  const OcrBlock({required this.text, required this.lines});

  @override
  List<Object?> get props => [text, lines];
}

class OcrLine extends Equatable {
  final String text;
  final Rect box;
  final OcrEngineScript script;
  final List<String> languages;
  final double? confidence;

  const OcrLine({
    required this.text,
    required this.box,
    required this.script,
    this.languages = const <String>[],
    this.confidence,
  });

  @override
  List<Object?> get props => [text, box, script, languages, confidence];
}

class OcrPageResult extends Equatable {
  final String bookId;
  final int pageNumber;
  final String text;
  final List<OcrBlock> blocks;
  final List<OcrLine> lines;
  final OcrScriptMode mode;
  final Set<OcrEngineScript> scriptsUsed;
  final Set<String> detectedLanguages;
  final OcrSource source;
  final OcrStatus status;
  final String? errorMessage;
  final List<String> notes;

  /// Set when OCR ran on a user-selected area instead of the whole page.
  final OcrRegion? region;

  /// Cloud OCR only: provider/model that actually answered (OCR-6).
  final String? providerId;
  final String? modelId;

  const OcrPageResult({
    required this.bookId,
    required this.pageNumber,
    required this.text,
    this.blocks = const <OcrBlock>[],
    this.lines = const <OcrLine>[],
    this.mode = OcrScriptMode.latin,
    this.scriptsUsed = const <OcrEngineScript>{},
    this.detectedLanguages = const <String>{},
    required this.source,
    required this.status,
    this.errorMessage,
    this.notes = const <String>[],
    this.region,
    this.providerId,
    this.modelId,
  });

  OcrPageResult copyWith({
    String? bookId,
    int? pageNumber,
    String? text,
    List<OcrBlock>? blocks,
    List<OcrLine>? lines,
    OcrScriptMode? mode,
    Set<OcrEngineScript>? scriptsUsed,
    Set<String>? detectedLanguages,
    OcrSource? source,
    OcrStatus? status,
    String? errorMessage,
    List<String>? notes,
    OcrRegion? region,
    String? providerId,
    String? modelId,
  }) {
    return OcrPageResult(
      bookId: bookId ?? this.bookId,
      pageNumber: pageNumber ?? this.pageNumber,
      text: text ?? this.text,
      blocks: blocks ?? this.blocks,
      lines: lines ?? this.lines,
      mode: mode ?? this.mode,
      scriptsUsed: scriptsUsed ?? this.scriptsUsed,
      detectedLanguages: detectedLanguages ?? this.detectedLanguages,
      source: source ?? this.source,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      notes: notes ?? this.notes,
      region: region ?? this.region,
      providerId: providerId ?? this.providerId,
      modelId: modelId ?? this.modelId,
    );
  }

  bool get isSuccess => status == OcrStatus.success && text.trim().isNotEmpty;
  bool get isEmpty => text.trim().isEmpty;

  @override
  List<Object?> get props => [
    bookId,
    pageNumber,
    text,
    blocks,
    lines,
    mode,
    scriptsUsed,
    detectedLanguages,
    source,
    status,
    errorMessage,
    notes,
    region?.cacheKey,
    providerId,
    modelId,
  ];
}
