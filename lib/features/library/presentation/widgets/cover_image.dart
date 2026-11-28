import 'package:material_ui/material_ui.dart';

import '../../domain/cover/cover_thumbnail_service.dart';
import '../../domain/models/book_list_item.dart';
import 'cover_placeholder.dart';

/// Requests one cached cover and cancels it when scrolled away or replaced.
class CoverImage extends StatefulWidget {
  const CoverImage({
    super.key,
    required this.item,
    required this.service,
    required this.requestWidthPx,
  });

  final BookListItem item;
  final CoverThumbnailService service;
  final int requestWidthPx;

  @override
  State<CoverImage> createState() => _CoverImageState();
}

class _CoverImageState extends State<CoverImage> {
  CoverHandle? _handle;
  CoverResult? _result;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(CoverImage old) {
    super.didUpdateWidget(old);
    if (old.item.id != widget.item.id ||
        old.item.contentHash != widget.item.contentHash ||
        old.requestWidthPx != widget.requestWidthPx ||
        !identical(old.service, widget.service)) {
      _handle?.cancel();
      _result = null;
      _load();
    }
  }

  @override
  void dispose() {
    _handle?.cancel();
    super.dispose();
  }

  void _load() {
    final handle = widget.service.request(
      CoverRequest(
        bookId: widget.item.id,
        contentHash: widget.item.contentHash,
        absolutePdfPath: widget.item.absolutePath,
        targetWidthPx: widget.requestWidthPx,
      ),
    );
    _handle = handle;
    handle.future.then(
      (result) {
        if (!mounted || !identical(_handle, handle)) return;
        setState(() => _result = result);
      },
      onError: (Object error, StackTrace stack) {
        if (!mounted || !identical(_handle, handle)) return;
        setState(
          () => _result = const CoverUnavailable(CoverFailureReason.unknown),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return switch (result) {
      CoverReady(:final file) => Image.file(
        file,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        cacheWidth: widget.requestWidthPx,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) =>
            const CoverPlaceholder.failure(reason: CoverFailureReason.corrupt),
      ),
      CoverUnavailable(:final reason) => CoverPlaceholder.failure(
        reason: reason,
      ),
      null => const CoverPlaceholder.loading(),
    };
  }
}
