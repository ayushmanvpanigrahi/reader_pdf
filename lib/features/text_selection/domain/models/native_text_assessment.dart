import '../native_text_quality.dart';

/// Result of checking a page's native PDF text layer (OCR-4).
class NativeTextAssessment {
  const NativeTextAssessment({
    required this.quality,
    required this.reason,
    required this.text,
  });

  final TextQuality quality;
  final String? reason;
  final String text;

  bool get shouldOfferOcr => quality != TextQuality.ok;

  /// User-facing explanation for why OCR is suggested, or null when the
  /// native layer can be trusted.
  String? get ocrSuggestion => switch (quality) {
    TextQuality.ok => null,
    TextQuality.empty => 'This page has no readable text layer. Try OCR.',
    TextQuality.suspicious =>
      "This page's text layer looks unreliable${reason == null ? '' : ' ($reason)'}. Try OCR.",
  };
}
