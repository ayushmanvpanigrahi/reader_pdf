import 'package:equatable/equatable.dart';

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

class OcrPageResult extends Equatable {
  final String bookId;
  final int pageNumber;
  final String text;
  final List<OcrBlock> blocks;
  final OcrSource source;
  final OcrStatus status;
  final String? errorMessage;

  const OcrPageResult({
    required this.bookId,
    required this.pageNumber,
    required this.text,
    this.blocks = const [],
    required this.source,
    required this.status,
    this.errorMessage,
  });

  bool get isSuccess => status == OcrStatus.success && text.trim().isNotEmpty;
  bool get isEmpty => text.trim().isEmpty;

  @override
  List<Object?> get props => [
    bookId,
    pageNumber,
    text,
    blocks,
    source,
    status,
    errorMessage,
  ];
}
