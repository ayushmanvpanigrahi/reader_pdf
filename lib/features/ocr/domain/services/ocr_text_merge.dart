import 'dart:math' as math;
import 'dart:ui';

import '../models/ocr_page_result.dart';

/// True for code points in the Devanagari block and the common Vedic
/// extension ranges used by Sanskrit documents.
bool isDevanagariCodePoint(int cp) =>
    (cp >= 0x0900 && cp <= 0x097F) ||
    (cp >= 0xA8E0 && cp <= 0xA8FF) ||
    (cp >= 0x1CD0 && cp <= 0x1CFF);

/// Includes basic Latin, Latin-1, Latin Extended-A/B and IAST dotted letters.
bool isLatinLetterCodePoint(int cp) =>
    (cp >= 0x41 && cp <= 0x5A) ||
    (cp >= 0x61 && cp <= 0x7A) ||
    (cp >= 0xC0 && cp <= 0x24F) ||
    (cp >= 0x1E00 && cp <= 0x1EFF);

int devanagariCount(String text) =>
    text.runes.where(isDevanagariCodePoint).length;

int letterCount(String text) => text.runes
    .where((cp) => isDevanagariCodePoint(cp) || isLatinLetterCodePoint(cp))
    .length;

/// Fraction of the smaller rectangle covered by the intersection.
double overlapRatio(Rect a, Rect b) {
  final intersection = a.intersect(b);
  if (intersection.width <= 0 || intersection.height <= 0) return 0;
  final smallerArea = math.min(a.width * a.height, b.width * b.height);
  if (smallerArea <= 0) return 0;
  return (intersection.width * intersection.height) / smallerArea;
}

/// Combines Latin and Devanagari recognizer output.
///
/// Devanagari is trusted only when a line actually contains at least two
/// Devanagari code points. This prevents a Devanagari recognizer from replacing
/// clean IAST/Latin text with garbage when the two passes overlap.
List<OcrLine> mergeScripts(List<OcrLine> latin, List<OcrLine> deva) {
  final output = <OcrLine>[];
  final usedDeva = <int>{};

  for (final line in latin) {
    var matched = false;
    for (var i = 0; i < deva.length; i++) {
      if (overlapRatio(line.box, deva[i].box) < 0.5) continue;
      matched = true;
      if (usedDeva.add(i)) {
        output.add(devanagariCount(deva[i].text) >= 2 ? deva[i] : line);
      }
      break;
    }
    if (!matched && letterCount(line.text) > 0) {
      output.add(line);
    }
  }

  for (var i = 0; i < deva.length; i++) {
    if (!usedDeva.contains(i) && devanagariCount(deva[i].text) >= 2) {
      output.add(deva[i]);
    }
  }

  return output;
}

/// Groups lines by baseline and orders rows top-to-bottom, lines left-to-right.
///
/// Known limitation: multi-column pages are ordered by row, not by column.
List<List<OcrLine>> orderForReading(List<OcrLine> lines) {
  if (lines.isEmpty) return const <List<OcrLine>>[];

  final heights = lines.map((line) => line.box.height).toList()..sort();
  final medianHeight = heights[heights.length ~/ 2];
  final tolerance = medianHeight > 0 ? medianHeight * 0.5 : 1.0;

  final sorted = [...lines]
    ..sort((a, b) => a.box.center.dy.compareTo(b.box.center.dy));

  final rows = <List<OcrLine>>[];
  for (final line in sorted) {
    if (rows.isNotEmpty &&
        (line.box.center.dy - rows.last.first.box.center.dy).abs() <
            tolerance) {
      rows.last.add(line);
    } else {
      rows.add(<OcrLine>[line]);
    }
  }

  for (final row in rows) {
    row.sort((a, b) => a.box.left.compareTo(b.box.left));
  }
  return rows;
}

/// Joins ordered rows into display text: spaces within a row, newlines between.
String rowsToText(List<List<OcrLine>> rows) => rows
    .map(
      (row) => row
          .map((line) => line.text.trim())
          .where((text) => text.isNotEmpty)
          .join(' '),
    )
    .where((rowText) => rowText.isNotEmpty)
    .join('\n');
