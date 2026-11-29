import 'dart:collection';

import 'package:equatable/equatable.dart';

import '../models/ocr_capabilities.dart';
import '../models/ocr_page_result.dart';
import '../models/ocr_region.dart';

/// Identity of one OCR result. Include the engine version so model updates
/// cannot silently reuse results produced by an older recognizer.
class OcrCacheKey extends Equatable {
  const OcrCacheKey({
    required this.bookId,
    required this.filePath,
    required this.pageNumber,
    required this.mode,
    required this.engineVersion,
    this.contentVersion = '',
    this.region,
  });

  final String bookId;
  final String filePath;
  final int pageNumber;
  final OcrScriptMode mode;
  final String engineVersion;
  final String contentVersion;

  /// Null for whole-page OCR; a selected crop gets its own cache entry.
  final OcrRegion? region;

  @override
  List<Object?> get props => [
    bookId,
    filePath,
    pageNumber,
    mode,
    engineVersion,
    contentVersion,
    region?.cacheKey,
  ];

  @override
  String toString() =>
      'OcrCacheKey($bookId, $filePath, page=$pageNumber, mode=${mode.name}, '
      'engine=$engineVersion, content=$contentVersion, '
      'region=${region?.cacheKey ?? 'page'})';
}

abstract interface class IOcrResultCache {
  OcrPageResult? get(OcrCacheKey key);

  void put(OcrCacheKey key, OcrPageResult result);

  /// Removes cached pages for [bookId], or everything when it is null.
  void removeWhere({String? bookId});

  void clear();

  int get length;
}

/// Small LRU cache. OCR results are immutable, so no cloning is required.
class InMemoryOcrResultCache implements IOcrResultCache {
  InMemoryOcrResultCache({this.maxEntries = 24});

  final int maxEntries;
  final LinkedHashMap<OcrCacheKey, OcrPageResult> _entries =
      LinkedHashMap<OcrCacheKey, OcrPageResult>();

  @override
  int get length => _entries.length;

  @override
  OcrPageResult? get(OcrCacheKey key) {
    final result = _entries[key];
    if (result == null) return null;
    // Refresh LRU order.
    _entries
      ..remove(key)
      ..[key] = result;
    return result;
  }

  @override
  void put(OcrCacheKey key, OcrPageResult result) {
    _entries.remove(key);
    _entries[key] = result;
    while (_entries.length > maxEntries && _entries.isNotEmpty) {
      _entries.remove(_entries.keys.first);
    }
  }

  @override
  void removeWhere({String? bookId}) {
    if (bookId == null) {
      _entries.clear();
      return;
    }
    final keys = _entries.keys
        .where((key) => key.bookId == bookId)
        .toList(growable: false);
    for (final key in keys) {
      _entries.remove(key);
    }
  }

  @override
  void clear() => _entries.clear();
}
