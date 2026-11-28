import 'package:material_ui/material_ui.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../library/domain/models/book.dart';
import '../cubit/pdf_reader_state.dart';
import 'pdf_page_slider.dart';
import 'reader_action.dart';
import 'reader_header.dart';
import 'reader_top_scrim.dart';

class PdfControlsOverlay extends StatelessWidget {
  const PdfControlsOverlay({
    super.key,
    required this.book,
    required this.state,
    required this.actions,
    required this.onToggleScrollDirection,
    required this.onPageSelected,
    required this.onBack,
    required this.onOpenMenu,
  });

  final Book book;
  final PdfReaderLoaded state;
  final List<ReaderAction> actions;
  final VoidCallback onToggleScrollDirection;
  final ValueChanged<int> onPageSelected;
  final VoidCallback onBack;
  final VoidCallback onOpenMenu;

  String _formatFileSize(int bytes) {
    if (bytes <= 0) return 'PDF';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final subtitle = state.totalPages > 1
        ? '${_formatFileSize(book.fileSize)} · ${state.totalPages} pages'
        : _formatFileSize(book.fileSize);

    return AnimatedOpacity(
      opacity: state.showControls ? 1.0 : 0.0,
      duration: reduceMotion ? Duration.zero : AppMotion.surfaceEnter,
      curve: AppMotion.surfaceEnterCurve,
      child: IgnorePointer(
        ignoring: !state.showControls,
        child: Stack(
          children: [
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: ReaderTopScrim(),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.lg,
                    vertical: Space.sm,
                  ),
                  child: ReaderHeader(
                    title: book.title,
                    subtitle: subtitle,
                    actions: actions,
                    onBack: onBack,
                    onOpenMenu: onOpenMenu,
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.lg,
                    Space.sm,
                    Space.lg,
                    Space.md,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Semantics(
                            button: true,
                            label: 'Toggle scroll direction',
                            child: Tooltip(
                              message: state.scrollDirection == Axis.vertical
                                  ? 'Switch to horizontal scroll'
                                  : 'Switch to vertical scroll',
                              child: Material(
                                color: colors.surfaceContainerHigh,
                                shape: CircleBorder(
                                  side: BorderSide(
                                    color: colors.outlineVariant.withValues(
                                      alpha: 0.4,
                                    ),
                                  ),
                                ),
                                elevation: 4,
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: onToggleScrollDirection,
                                  child: SizedBox(
                                    width: ControlSize.minTouchTarget,
                                    height: ControlSize.minTouchTarget,
                                    child: Icon(
                                      state.scrollDirection == Axis.vertical
                                          ? Icons.swap_vert
                                          : Icons.swap_horiz,
                                      size: ControlSize.iconMd,
                                      color: colors.onSurface,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Space.sm),
                      PdfPageSlider(
                        currentPage: state.currentPage,
                        totalPages: state.totalPages,
                        onPageSelected: onPageSelected,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
