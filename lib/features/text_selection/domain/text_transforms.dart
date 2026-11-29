/// Joins paragraphs and line breaks into a single clean line (UI_03 §6.8).
///
/// When [joinHyphenated] is true, soft or trailing hyphens followed by a line
/// break and a lowercase letter are joined without a space.
String toSingleLine(String input, {bool joinHyphenated = false}) {
  var s = input.replaceAll(RegExp(r'\r\n|\r|\u2028|\u2029|\u0085'), '\n');
  if (joinHyphenated) {
    s = s.replaceAllMapped(
      RegExp(r'(\p{L})[-\u00AD]\s*\n\s*(\p{Ll})', unicode: true),
      (m) => '${m[1]}${m[2]}',
    );
  }
  s = s.replaceAll('\u00AD', '');
  s = s.replaceAll(RegExp(r'\s*\n\s*'), ' ');
  s = s.replaceAll(RegExp(r'[ \t\u00A0]{2,}'), ' ');
  return s.trim();
}

/// Replaces common OCR confusions at the end of Devanagari lines only.
///
/// Explicit action with Undo: never applied to OCR output automatically.
String cleanDevanagariPunctuation(String input) {
  var text = input;
  text = text.replaceAllMapped(
    RegExp(r'([\u0900-\u097F])\s*(\|\||II|\|I|I\|)\s*$', multiLine: true),
    (match) => '${match[1]} ॥',
  );
  text = text.replaceAllMapped(
    RegExp(r'([\u0900-\u097F])\s*(\||I)\s*$', multiLine: true),
    (match) => '${match[1]} ।',
  );
  return text;
}
