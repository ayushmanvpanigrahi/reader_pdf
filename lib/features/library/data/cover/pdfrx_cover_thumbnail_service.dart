import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:pdfrx/pdfrx.dart';

import '../../domain/cover/cover_cache_key.dart';
import '../../domain/cover/cover_thumbnail_service.dart';
import 'thumbnail_queue.dart';

/// Injectable renderer; tests supply a fake so no PDF engine is required.
typedef CoverRenderer = Future<CoverResult> Function(
  CoverRequest request,
  File outputFile,
);

final class _SharedRender {
  _SharedRender(this.handle);

  final CoverHandle handle;
  final List<Completer<CoverResult>> completers = <Completer<CoverResult>>[];
}

/// Disk-cached, queue-throttled cover service backed by pdfrx by default.
final class PdfrxCoverThumbnailService implements CoverThumbnailService {
  PdfrxCoverThumbnailService({
    required Directory cacheDirectory,
    ThumbnailQueue? queue,
    CoverRenderer? renderer,
    this.renderTimeout = const Duration(seconds: 15),
  }) : _cache = Directory(p.join(cacheDirectory.path, 'covers')),
       _queue = queue ?? ThumbnailQueue(),
       _renderer = renderer ?? renderCoverWithPdfrx;

  final Directory _cache;
  final ThumbnailQueue _queue;
  final CoverRenderer _renderer;
  final Duration renderTimeout;

  final Map<String, _SharedRender> _inFlight = <String, _SharedRender>{};

  ThumbnailQueue get queue => _queue;

  Directory get cacheDirectory => _cache;

  @override
  CoverHandle request(CoverRequest request) {
    final bucket = coverWidthBucket(request.targetWidthPx);
    final key = coverCacheKey(
      bookId: request.bookId,
      contentHash: request.contentHash,
      bucket: bucket,
    );
    final file = File(p.join(_cache.path, key));

    final cached = _readCache(file);
    if (cached != null) {
      return CoverHandle(Future<CoverResult>.value(CoverReady(cached)), () {});
    }

    final shared = _inFlight.putIfAbsent(key, () {
      final queueHandle = _queue.submit(
        () => _renderWithTimeout(request, file),
      );
      final entry = _SharedRender(queueHandle);
      queueHandle.future.then(
        (result) => _finish(key, entry, result),
        onError: (Object error, StackTrace stack) {
          _finish(key, entry, CoverUnavailable(_classify(error)));
        },
      );
      return entry;
    });

    final completer = Completer<CoverResult>();
    shared.completers.add(completer);
    return CoverHandle(completer.future, () {
      if (!completer.isCompleted) {
        completer.complete(
          const CoverUnavailable(CoverFailureReason.cancelled),
        );
      }
      shared.completers.remove(completer);
      if (shared.completers.isEmpty) {
        shared.handle.cancel();
        if (identical(_inFlight[key], shared)) {
          _inFlight.remove(key);
        }
      }
    });
  }

  @override
  Future<void> deleteCoversForBook(String bookId) async {
    if (kIsWeb) return;
    final safeId = bookId.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final prefix = '${safeId}_';
    try {
      if (!_cache.existsSync()) return;
      for (final entity in _cache.listSync()) {
        final name = p.basename(entity.path);
        if (name.startsWith(prefix)) {
          try {
            entity.deleteSync();
          } catch (_) {
            // Best effort: a locked cache file is regenerated on next miss.
          }
        }
      }
    } catch (_) {
      // Cache cleanup never blocks deletion of the book itself.
    }
  }

  Future<CoverResult> _renderWithTimeout(CoverRequest request, File out) async {
    try {
      return await _renderer(request, out).timeout(renderTimeout);
    } on TimeoutException catch (_) {
      return const CoverUnavailable(CoverFailureReason.timeout);
    } catch (error) {
      return CoverUnavailable(_classify(error));
    }
  }

  void _finish(String key, _SharedRender shared, CoverResult result) {
    if (identical(_inFlight[key], shared)) {
      _inFlight.remove(key);
    }
    for (final completer in List<Completer<CoverResult>>.of(
      shared.completers,
    )) {
      if (!completer.isCompleted) completer.complete(result);
    }
    shared.completers.clear();
  }

  static CoverFailureReason _classify(Object error) => switch (error) {
    PdfPasswordException() => CoverFailureReason.locked,
    PdfException() => CoverFailureReason.corrupt,
    FileSystemException() => CoverFailureReason.missingFile,
    TimeoutException() => CoverFailureReason.timeout,
    _ => CoverFailureReason.unknown,
  };

  static File? _readCache(File file) {
    try {
      if (!file.existsSync()) return null;
      if (file.lengthSync() < 8) {
        _tryDelete(file);
        return null;
      }
      final handle = file.openSync();
      try {
        final signature = handle.readSync(8);
        const png = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
        for (var i = 0; i < png.length; i++) {
          if (signature[i] != png[i]) {
            _tryDelete(file);
            return null;
          }
        }
      } finally {
        handle.closeSync();
      }
      return file;
    } catch (_) {
      _tryDelete(file);
      return null;
    }
  }

  static void _tryDelete(File file) {
    try {
      if (file.existsSync()) file.deleteSync();
    } catch (_) {
      // A failed delete is treated as a cache miss; the next render overwrites.
    }
  }
}

/// Renders page 1 of a PDF into a PNG cache file using pdfrx.
///
/// Verified against installed pdfrx 2.13.1 / pdfrx_engine 0.9.6:
/// `backgroundColor` is an AARRGGBB `int?`, `createImage()` is the
/// `PdfImageExt` extension, and `dispose()` must be called on all three
/// resources. No `image` package and no manual pixel-format handling.
Future<CoverResult> renderCoverWithPdfrx(CoverRequest request, File out) async {
  if (kIsWeb) return const CoverUnavailable(CoverFailureReason.unknown);

  final source = File(request.absolutePdfPath);
  if (!await source.exists()) {
    return const CoverUnavailable(CoverFailureReason.missingFile);
  }

  PdfDocument? document;
  PdfImage? pdfImage;
  ui.Image? uiImage;

  try {
    document = await PdfDocument.openFile(request.absolutePdfPath);
    if (document.pages.isEmpty) {
      return const CoverUnavailable(CoverFailureReason.noPages);
    }

    final page = document.pages.first; // 0-based list == page 1
    final cancellationToken = page.createCancellationToken();
    final width = request.targetWidthPx;
    final height = (page.height * (width / page.width)).round().clamp(
      1,
      width * 3,
    );

    pdfImage = await page.render(
      fullWidth: width.toDouble(),
      fullHeight: height.toDouble(),
      backgroundColor: 0xFFFFFFFF,
      cancellationToken: cancellationToken,
    );
    if (pdfImage == null) {
      return const CoverUnavailable(CoverFailureReason.corrupt);
    }

    uiImage = await pdfImage.createImage();
    final byteData = await uiImage.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) {
      return const CoverUnavailable(CoverFailureReason.unknown);
    }

    await out.parent.create(recursive: true);
    final tmp = File('${out.path}.tmp');
    await tmp.writeAsBytes(
      byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      ),
      flush: true,
    );
    await tmp.rename(out.path);
    return CoverReady(out);
  } on PdfPasswordException catch (_) {
    return const CoverUnavailable(CoverFailureReason.locked);
  } on PdfException catch (_) {
    return const CoverUnavailable(CoverFailureReason.corrupt);
  } on FileSystemException catch (_) {
    return const CoverUnavailable(CoverFailureReason.missingFile);
  } catch (_) {
    return const CoverUnavailable(CoverFailureReason.unknown);
  } finally {
    uiImage?.dispose();
    pdfImage?.dispose();
    await document?.dispose();
  }
}
