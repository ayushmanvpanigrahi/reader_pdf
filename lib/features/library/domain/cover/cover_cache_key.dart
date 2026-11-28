import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// Bump when the cover rendering logic changes so stale PNGs are not reused.
const int coverRendererVersion = 1;

/// Render widths used by the library grid.
const Set<int> coverWidthBuckets = {256, 384, 512};

/// Snaps a device-pixel request width up to the nearest supported bucket.
int coverWidthBucket(int requestedWidthPx) {
  if (requestedWidthPx <= 256) return 256;
  if (requestedWidthPx <= 384) return 384;
  return 512;
}

/// Builds a deterministic disk-cache name. Never uses [Object.hashCode].
String coverCacheKey({
  required String bookId,
  required String contentHash,
  required int bucket,
  int version = coverRendererVersion,
}) {
  final safeBookId = _safeFilePart(bookId);
  final shortHash = _safeFilePart(contentHash);
  final hash12 =
      (shortHash.length >= 12 ? shortHash.substring(0, 12) : shortHash)
          .padRight(12, '0');
  final safeBucket = bucket < 256
      ? 256
      : bucket > 512
      ? 512
      : bucket;
  return '${safeBookId}_${hash12}_${safeBucket}_v$version.png';
}

/// Stable content fingerprint derived from metadata + file modification time.
///
/// The current `books` table has no hash column; the managed PDF is app-owned
/// and is replaced only by re-import, so this changes whenever the file
/// content can realistically change. It is stable across process restarts.
String contentHashForBook({
  required String bookId,
  required int fileSize,
  required int modifiedMicroseconds,
}) {
  final input = utf8.encode('$bookId|$fileSize|$modifiedMicroseconds');
  return sha256.convert(input).toString();
}

/// Last-modified time in microseconds, or 0 when the file cannot be stat-ed.
int fileModifiedMicroseconds(String absolutePath) {
  try {
    return File(absolutePath).statSync().modified.microsecondsSinceEpoch;
  } catch (_) {
    return 0;
  }
}

String _safeFilePart(String value) {
  final cleaned = value.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  return cleaned.isEmpty ? 'unknown' : cleaned;
}
