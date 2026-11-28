import 'dart:io';

/// App-owned contract for library cover thumbnails.
///
/// Implementations must never expose absolute PDF paths to storage; callers
/// resolve the managed relative path before creating a [CoverRequest].
abstract interface class CoverThumbnailService {
  /// Requests a cover, returning a handle that can be cancelled when the
  /// requesting card scrolls away.
  CoverHandle request(CoverRequest request);

  /// Deletes all cached cover files (including temporary files) for a book.
  Future<void> deleteCoversForBook(String bookId);
}

/// Immutable description of one cover render request.
final class CoverRequest {
  const CoverRequest({
    required this.bookId,
    required this.contentHash,
    required this.absolutePdfPath,
    required this.targetWidthPx,
  });

  final String bookId;
  final String contentHash;
  final String absolutePdfPath;
  final int targetWidthPx;
}

/// A cancellable handle for one [CoverRequest].
final class CoverHandle {
  CoverHandle(this.future, this.cancel);

  final Future<CoverResult> future;
  final void Function() cancel;
}

/// Typed outcome of a cover request. Failure reasons stay distinct so the UI
/// can show an honest placeholder instead of one generic "no cover" state.
sealed class CoverResult {
  const CoverResult();
}

final class CoverReady extends CoverResult {
  const CoverReady(this.file);

  final File file;
}

final class CoverUnavailable extends CoverResult {
  const CoverUnavailable(this.reason);

  final CoverFailureReason reason;
}

enum CoverFailureReason {
  missingFile,
  locked,
  corrupt,
  noPages,
  cancelled,
  timeout,
  unknown,
}

extension CoverFailureReasonMessage on CoverFailureReason {
  String get message => switch (this) {
    CoverFailureReason.missingFile => 'File not found',
    CoverFailureReason.locked => 'Password protected',
    CoverFailureReason.corrupt => 'Cannot read this PDF',
    CoverFailureReason.noPages => 'No pages',
    CoverFailureReason.cancelled => 'Cancelled',
    CoverFailureReason.timeout => 'Preview timed out',
    CoverFailureReason.unknown => 'Preview unavailable',
  };
}
