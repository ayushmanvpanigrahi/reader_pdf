import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../ocr/domain/models/ocr_region.dart';

/// Modal gesture layer for OCR-5 "Select area".
///
/// The overlay stores the drag in document coordinates, so it stays correct
/// while the user zooms or pans. It converts to rotated page points only when
/// handing a region to the OCR service.
class RegionSelectionOverlay extends StatefulWidget {
  const RegionSelectionOverlay({
    super.key,
    required this.controller,
    required this.pageNumber,
    required this.onRun,
    required this.onCancel,
  });

  final PdfViewerController controller;
  final int pageNumber;
  final ValueChanged<OcrRegion> onRun;
  final VoidCallback onCancel;

  @override
  State<RegionSelectionOverlay> createState() => _RegionSelectionOverlayState();
}

class _RegionSelectionOverlayState extends State<RegionSelectionOverlay> {
  Offset? _startDocument;
  Offset? _endDocument;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant RegionSelectionOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
    }
    if (oldWidget.pageNumber != widget.pageNumber) {
      _clearSelection();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  void _clearSelection() {
    if (_startDocument == null && _endDocument == null) return;
    setState(() {
      _startDocument = null;
      _endDocument = null;
    });
  }

  Rect? get _pageDocumentRect {
    final controller = widget.controller;
    if (!controller.isReady) return null;
    final pageIndex = widget.pageNumber - 1;
    final pages = controller.document.pages;
    final layouts = controller.layout.pageLayouts;
    if (pageIndex < 0 ||
        pageIndex >= pages.length ||
        pageIndex >= layouts.length) {
      return null;
    }
    return layouts[pageIndex];
  }

  Offset _clampToPage(Offset point, Rect page) {
    return Offset(
      point.dx.clamp(page.left, page.right),
      point.dy.clamp(page.top, page.bottom),
    );
  }

  Rect? get _selectionDocumentRect {
    final start = _startDocument;
    final end = _endDocument;
    if (start == null || end == null) return null;
    return Rect.fromPoints(start, end);
  }

  Rect? get _selectionLocalRect {
    final selection = _selectionDocumentRect;
    if (selection == null || !widget.controller.isReady) return null;
    final topLeft = widget.controller.documentToLocal(selection.topLeft);
    final bottomRight = widget.controller.documentToLocal(
      selection.bottomRight,
    );
    return Rect.fromPoints(topLeft, bottomRight);
  }

  OcrRegion? _buildRegion(Rect pageDocumentRect) {
    final selection = _selectionDocumentRect;
    if (selection == null || !widget.controller.isReady) return null;

    final pageIndex = widget.pageNumber - 1;
    final page = widget.controller.document.pages[pageIndex];
    final pageSize = Size(page.width, page.height);

    // Both rects are in document space, so this is a zoom-independent ratio.
    final local = selection.translate(
      -pageDocumentRect.left,
      -pageDocumentRect.top,
    );
    final scaleX = pageSize.width / pageDocumentRect.width;
    final scaleY = pageSize.height / pageDocumentRect.height;
    final region = OcrRegion(
      rect: Rect.fromLTWH(
        local.left * scaleX,
        local.top * scaleY,
        local.width * scaleX,
        local.height * scaleY,
      ),
    );
    return region.clampedToPages(pageSize);
  }

  void _onPanStart(DragStartDetails details) {
    final page = _pageDocumentRect;
    final document = widget.controller.globalToDocument(details.globalPosition);
    if (page == null || document == null || !page.contains(document)) return;
    final clamped = _clampToPage(document, page);
    setState(() {
      _startDocument = clamped;
      _endDocument = clamped;
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final page = _pageDocumentRect;
    final document = widget.controller.globalToDocument(details.globalPosition);
    if (page == null || document == null || _startDocument == null) return;
    setState(() {
      _endDocument = _clampToPage(document, page);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    // Keep the rectangle so the user can inspect it and press Run OCR.
  }

  void _onPanCancel() {
    // Keep any rectangle the user already drew.
  }

  void _runOcr() {
    final page = _pageDocumentRect;
    final region = page == null ? null : _buildRegion(page);
    if (region == null || !region.isValid) {
      _clearSelection();
      return;
    }
    widget.onRun(region);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final page = _pageDocumentRect;
    final selection = _selectionLocalRect;
    final hasSelection = selection != null && selection.width >= 8;

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: _onPanStart,
            onPanUpdate: _onPanUpdate,
            onPanEnd: _onPanEnd,
            onPanCancel: _onPanCancel,
            child: CustomPaint(
              painter: _RegionPainter(
                pageRect: page == null
                    ? null
                    : Rect.fromPoints(
                        widget.controller.documentToLocal(page.topLeft),
                        widget.controller.documentToLocal(page.bottomRight),
                      ),
                selectionRect: selection,
                color: colors.primary,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
        Positioned(
          top: MediaQuery.of(context).padding.top + Space.sm,
          left: Space.md,
          right: Space.md,
          child: Center(
            child: Material(
              color: colors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(Radii.lg),
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.md,
                  vertical: Space.sm,
                ),
                child: Text(
                  'Drag over the text, then tap Run OCR',
                  style: AppText.bodySm.copyWith(color: colors.onSurface),
                ),
              ),
            ),
          ),
        ),
        if (hasSelection)
          Positioned(
            left: Space.md,
            right: Space.md,
            bottom: MediaQuery.of(context).padding.bottom + Space.lg,
            child: Center(
              child: Material(
                color: colors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(Radii.lg),
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.sm),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton.icon(
                        onPressed: _runOcr,
                        icon: const Icon(Icons.document_scanner_outlined),
                        label: const Text('Run OCR'),
                      ),
                      const SizedBox(width: Space.xs),
                      TextButton(
                        onPressed: () {
                          _clearSelection();
                          widget.onCancel();
                        },
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _RegionPainter extends CustomPainter {
  const _RegionPainter({
    required this.pageRect,
    required this.selectionRect,
    required this.color,
  });

  final Rect? pageRect;
  final Rect? selectionRect;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final page = pageRect;
    if (page != null) {
      canvas.drawRect(
        page,
        Paint()
          ..color = color.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    final selection = selectionRect;
    if (selection == null || selection.isEmpty) return;

    canvas.drawRect(selection, Paint()..color = color.withValues(alpha: 0.12));
    canvas.drawRect(
      selection,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final handle = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    const radius = 5.0;
    for (final corner in <Offset>[
      selection.topLeft,
      selection.topRight,
      selection.bottomLeft,
      selection.bottomRight,
    ]) {
      canvas.drawCircle(corner, radius, handle);
      canvas.drawCircle(
        corner,
        radius + 2,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RegionPainter oldDelegate) {
    return oldDelegate.pageRect != pageRect ||
        oldDelegate.selectionRect != selectionRect ||
        oldDelegate.color != color;
  }
}
