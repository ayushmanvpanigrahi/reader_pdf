/// Conservative quality check for a native PDF text layer.
///
/// Many Devanagari PDFs contain a text layer built from legacy fonts (Kruti
/// Dev, Chanakya) or missing `ToUnicode` maps. Those layers look like text but
/// are unusable. This check runs entirely on device and never logs the text.
///
/// See OCR_DEVANAGARI_MULTISCRIPT_GUIDE.md §8.
enum TextQuality { ok, empty, suspicious }

/// Assesses extracted PDF text before deciding whether to trust it.
///
/// [pageHasImages] lets callers that know the page is image-dominated flag
/// very short text layers as suspicious; unknown callers can leave it false.
({TextQuality quality, String? reason}) assessNativeText(
  String text, {
  bool pageHasImages = false,
}) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) {
    return (quality: TextQuality.empty, reason: 'No text layer');
  }

  final runes = trimmed.runes.toList();
  final pua = runes.where((r) => r >= 0xE000 && r <= 0xF8FF).length;
  final replacement = runes.where((r) => r == 0xFFFD).length;
  if (replacement > 0 || pua / runes.length > 0.02) {
    return (
      quality: TextQuality.suspicious,
      reason: 'Private-use or replacement characters',
    );
  }

  final words = trimmed
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  final badStart = words.where((word) {
    final first = word.runes.first;
    return (first >= 0x093E && first <= 0x094F) ||
        (first >= 0x0901 && first <= 0x0903);
  }).length;
  if (words.length >= 10 && badStart / words.length > 0.05) {
    return (quality: TextQuality.suspicious, reason: 'Matra at word start');
  }

  if (pageHasImages && trimmed.length < 20) {
    return (quality: TextQuality.suspicious, reason: 'Image-dominated page');
  }

  return (quality: TextQuality.ok, reason: null);
}
