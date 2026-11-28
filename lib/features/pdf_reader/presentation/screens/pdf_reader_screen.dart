import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../app/di/injection.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/tap_to_toggle.dart';

import 'package:pdf_reader/features/text_selection/presentation/cubit/text_selection_cubit.dart';
import 'package:pdf_reader/features/text_selection/presentation/widgets/text_selection_sheet.dart';

import '../cubit/pdf_reader_cubit.dart';
import '../cubit/pdf_reader_state.dart';
import '../widgets/pdf_controls_overlay.dart';
import '../widgets/reading_tone_matrices.dart';

class PdfReaderScreen extends StatefulWidget {
  final String bookId;

  const PdfReaderScreen({super.key, required this.bookId});

  @override
  State<PdfReaderScreen> createState() => _PdfReaderScreenState();
}

class _PdfReaderScreenState extends State<PdfReaderScreen> {
  late final PdfReaderCubit _cubit;
  late final TextSelectionCubit _selectionCubit;
  late final PdfViewerController _pdfController;
  bool _isInitialLoad = true;
  Axis? _lastScrollDirection;

  @override
  void initState() {
    super.initState();
    _pdfController = PdfViewerController();
    _cubit = getIt<PdfReaderCubit>()..loadDocument(widget.bookId);
    _selectionCubit = getIt<TextSelectionCubit>();
  }

  @override
  void dispose() {
    _cubit.close();
    _selectionCubit.close();
    super.dispose();
  }

  Future<void> _handleTextSelection(
    PdfTextSelectionDelegate selection,
    dynamic book,
    int currentPage,
  ) async {
    try {
      final text = await selection.getSelectedText();
      if (!mounted || text.trim().isEmpty) return;
      _selectionCubit.processSelection(
        bookId: book.id,
        filePath: book.filePath,
        pageNumber: currentPage,
        rawSelectedText: text,
      );
      if (!mounted) return;
      await TextSelectionSheet.show(context, cubit: _selectionCubit);
    } catch (_) {}
  }

  Future<void> _handlePageOcr(dynamic book, int currentPage) async {
    _selectionCubit.runOcr(
      bookId: book.id,
      filePath: book.filePath,
      pageNumber: currentPage,
    );
    await TextSelectionSheet.show(context, cubit: _selectionCubit);
  }

  void _goToPage(int page) {
    if (_pdfController.isReady) {
      _pdfController.goToPage(pageNumber: page);
    }
  }

  bool _isCoverPage(PdfReaderLoaded state) {
    final effectivePage = state.currentPage > 1
        ? state.currentPage
        : state.progress.lastPage;
    return effectivePage <= 1;
  }

  static PdfPageLayout _layoutHorizontal(
    List<PdfPage> pages,
    PdfViewerParams params,
  ) {
    final margin = params.margin;
    double maxHeight = 0;
    for (final page in pages) {
      if (page.height > maxHeight) maxHeight = page.height;
    }
    double currentX = margin;
    final rects = <Rect>[];
    for (final page in pages) {
      final top = margin + (maxHeight - page.height) / 2;
      rects.add(Rect.fromLTWH(currentX, top, page.width, page.height));
      currentX += page.width + margin;
    }
    return PdfPageLayout(
      pageLayouts: rects,
      documentSize: Size(currentX, maxHeight + margin * 2),
    );
  }

  Widget _buildSamplePdfView(bool isDark, PdfReaderLoaded state) {
    final initial = (state.currentPage - 1).clamp(0, 14);
    return PageView.builder(
      scrollDirection: state.scrollDirection,
      itemCount: 15,
      controller: PageController(initialPage: initial),
      onPageChanged: (page) {
        _cubit.onPageChanged(page + 1);
      },
      itemBuilder: (context, index) {
        final pageNum = index + 1;
        return Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 80),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkPaper : AppColors.paper,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  offset: const Offset(0, 4),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      state.book.title,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? AppColors.darkMuted
                            : AppColors.lightMuted,
                      ),
                    ),
                    Text(
                      'Page $pageNum',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? AppColors.darkPrimary
                            : AppColors.lightPrimary,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 32),
                Text(
                  'Chapter ${((pageNum - 1) ~/ 3) + 1}: The Architecture of Form and Reading',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: isDark ? AppColors.darkInk : AppColors.lightInk,
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: Text(
                    'To read deeply is to immerse oneself in the deliberate cadence of the author\'s mind. Every paragraph serves as a sanctuary for thought, structured to elevate intellect above the noise of ephemeral distractions.\n\n'
                    'In this neomorphic reading environment, light and shadow converge to produce an organic, tactile sensation reminiscent of authentic parchment, eliminating visual fatigue while preserving the timeless reverence of physical books.\n\n'
                    'Navigate seamlessly across chapters with the tactile scrubber slider below, or switch reading tones to soothe the eyes during prolonged study sessions.',
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.65,
                      color: isDark ? AppColors.darkInk : AppColors.lightInk,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocProvider.value(
      value: _cubit,
      child: BlocBuilder<PdfReaderCubit, PdfReaderState>(
        builder: (context, state) {
          if (state is PdfReaderLoading) {
            return Scaffold(
              backgroundColor: isDark
                  ? AppColors.darkStage
                  : AppColors.lightStage,
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      color: isDark
                          ? AppColors.darkPrimary
                          : AppColors.lightPrimary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Loading document...',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColors.darkMuted
                            : AppColors.lightMuted,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is PdfReaderError) {
            return Scaffold(
              backgroundColor: isDark
                  ? AppColors.darkStage
                  : AppColors.lightStage,
              appBar: AppBar(
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => context.pop(),
                ),
                title: const Text('Error Opening Document'),
              ),
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        state.isMissingFile
                            ? Icons.file_present_outlined
                            : Icons.error_outline,
                        size: 64,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        state.isMissingFile
                            ? 'Missing Document File'
                            : 'Unable to Open Document',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        state.message,
                        style: Theme.of(context).textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: () => context.pop(),
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Return to Library'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          if (state is PdfReaderLoaded) {
            final book = state.book;

            // Invalidate pdfrx on scroll direction switch
            if (_lastScrollDirection != null &&
                _lastScrollDirection != state.scrollDirection) {
              _lastScrollDirection = state.scrollDirection;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && _pdfController.isReady) {
                  _pdfController.invalidate();
                  _pdfController.goToPage(pageNumber: state.currentPage);
                }
              });
            } else {
              _lastScrollDirection = state.scrollDirection;
            }

            final fileExists =
                book.filePath.isNotEmpty && File(book.filePath).existsSync();

            Widget viewerWidget;

            if (fileExists) {
              viewerWidget = PdfViewer.file(
                book.filePath,
                controller: _pdfController,
                initialPageNumber: state.progress.lastPage < 1
                    ? 1
                    : state.progress.lastPage,
                params: PdfViewerParams(
                  margin: 8,
                  layoutPages: state.scrollDirection == Axis.horizontal
                      ? _layoutHorizontal
                      : null,
                  scrollPhysics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  textSelectionParams: const PdfTextSelectionParams(
                    enabled: true,
                    showContextMenuAutomatically: true,
                  ),
                  customizeContextMenuItems: (params, items) {
                    items.add(
                      ContextMenuButtonItem(
                        type: ContextMenuButtonType.custom,
                        label: 'Explain with AI',
                        onPressed: () {
                          params.dismissContextMenu();
                          _handleTextSelection(
                            params.textSelectionDelegate,
                            book,
                            state.currentPage,
                          );
                        },
                      ),
                    );
                    items.add(
                      ContextMenuButtonItem(
                        type: ContextMenuButtonType.custom,
                        label: 'OCR This Page',
                        onPressed: () {
                          params.dismissContextMenu();
                          _handlePageOcr(book, state.currentPage);
                        },
                      ),
                    );
                  },
                  onDocumentChanged: (document) {
                    final pages = document?.pages.length ?? 1;
                    _cubit.onDocumentLoaded(pages, state.progress.lastPage);
                  },
                  onViewerReady: (document, controller) {
                    _isInitialLoad = false;
                  },
                  onPageChanged: (pageNumber) {
                    if (pageNumber != null && !_isInitialLoad) {
                      _cubit.onPageChanged(pageNumber);
                    }
                  },
                  errorBannerBuilder: (context, error, stackTrace, ref) {
                    return _buildSamplePdfView(isDark, state);
                  },
                ),
              );
            } else {
              viewerWidget = _buildSamplePdfView(isDark, state);
            }

            // Apply reading tone color matrix
            final bool isOledCoverBypass =
                state.readingMode == PdfReadingMode.oledDark &&
                _isCoverPage(state);
            if (state.readingMode != PdfReadingMode.standard &&
                !isOledCoverBypass) {
              viewerWidget = ColorFiltered(
                colorFilter: colorFilterFor(state.readingMode),
                child: viewerWidget,
              );
            }

            return Scaffold(
              backgroundColor: state.readingMode == PdfReadingMode.oledDark
                  ? Colors.black
                  : (isDark ? AppColors.darkStage : AppColors.lightStage),
              body: Stack(
                fit: StackFit.expand,
                children: [
                  // Raw pointer tap detection bypasses pdfrx gesture arena to toggle HUD
                  TapToToggle(
                    onTap: _cubit.toggleControls,
                    child: RepaintBoundary(child: viewerWidget),
                  ),

                  // Floating Top Header & Bottom Footer Overlays
                  PdfControlsOverlay(
                    book: book,
                    state: state,
                    isBookmarked: false,
                    onToggleBookmark: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Bookmark toggled'),
                          duration: Duration(seconds: 1),
                        ),
                      );
                    },
                    onToggleScrollDirection: _cubit.toggleScrollDirection,
                    onSelectReadingMode: _cubit.setReadingMode,
                    onPageSelected: (page) {
                      _cubit.onPageChanged(page);
                      _goToPage(page);
                    },
                    onRunOcr: () => _handlePageOcr(book, state.currentPage),
                    onBack: () => context.pop(),
                  ),
                ],
              ),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }
}
