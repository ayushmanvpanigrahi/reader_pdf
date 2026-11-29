import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../app/di/injection.dart';
import '../../../../core/design_system/design_system.dart';
import '../../../../core/widgets/tap_to_toggle.dart';
import '../../../ai/domain/repositories/ai_provider_settings_repository.dart';
import '../../../library/domain/models/book.dart';
import '../../../ocr/data/services/pdf_ocr_image_renderer.dart';
import '../../../ocr/domain/models/ocr_region.dart';
import '../../../ocr/domain/services/enhanced_ocr_settings.dart';
import '../../../text_selection/presentation/controllers/enhanced_ocr_flow.dart';
import '../../../text_selection/presentation/cubit/text_selection_cubit.dart';
import '../../../text_selection/presentation/widgets/text_selection_sheet.dart';
import '../cubit/pdf_reader_cubit.dart';
import '../cubit/pdf_reader_state.dart';
import '../widgets/pdf_controls_overlay.dart';
import '../widgets/reader_action.dart';
import '../widgets/region_selection_overlay.dart';
import '../widgets/reader_menu_drawer.dart';
import '../widgets/reading_tone_sheet.dart';
import '../widgets/reading_tone_matrices.dart';

class PdfReaderScreen extends StatefulWidget {
  final String bookId;

  const PdfReaderScreen({super.key, required this.bookId});

  @override
  State<PdfReaderScreen> createState() => _PdfReaderScreenState();
}

class _PdfReaderScreenState extends State<PdfReaderScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late final PdfReaderCubit _cubit;
  late final TextSelectionCubit _selectionCubit;
  late final EnhancedOcrFlow _enhancedFlow;
  late final PdfViewerController _pdfController;
  bool _isInitialLoad = true;
  bool _isBookmarked = false;
  bool _isSelectingOcrArea = false;

  Widget? _cachedViewer;
  String? _cachedBookId;
  Axis? _cachedScrollDirection;

  bool get _isOcrSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    _pdfController = PdfViewerController();
    _cubit = getIt<PdfReaderCubit>()..loadDocument(widget.bookId);
    _selectionCubit = getIt<TextSelectionCubit>();
    _enhancedFlow = EnhancedOcrFlow(
      renderer: getIt<IPdfOcrImageRenderer>(),
      providerSettings: getIt<IAiProviderSettingsRepository>(),
      consentSettings: getIt<EnhancedOcrSettings>(),
    );
  }

  @override
  void dispose() {
    _cubit.close();
    _selectionCubit.close();
    super.dispose();
  }

  int _currentPageOrDefault() {
    final current = _cubit.state;
    return current is PdfReaderLoaded ? current.currentPage : 1;
  }

  Future<void> _handleTextSelection(
    PdfTextSelectionDelegate selection,
    Book book,
  ) async {
    try {
      final text = await selection.getSelectedText();
      if (!mounted || text.trim().isEmpty) return;
      final page = _currentPageOrDefault();
      _selectionCubit.processSelection(
        bookId: book.id,
        filePath: book.filePath,
        pageNumber: page,
        rawSelectedText: text,
      );
      if (!mounted) return;
      await showTextSelectionSheet(
        context,
        cubit: _selectionCubit,
        onRetry: () => _selectionCubit.processSelection(
          bookId: book.id,
          filePath: book.filePath,
          pageNumber: page,
          rawSelectedText: text,
        ),
        onEnhancedOcrRequested: (region) => _requestEnhancedOcr(book, region),
        onExplainRequested: _showExplainPlaceholder,
      );
    } catch (_) {}
  }

  Future<void> _handlePageOcr(Book book) async {
    final page = _currentPageOrDefault();
    _selectionCubit.runOcr(
      bookId: book.id,
      filePath: book.filePath,
      pageNumber: page,
    );
    await showTextSelectionSheet(
      context,
      cubit: _selectionCubit,
      onRetry: () => _selectionCubit.runOcr(
        bookId: book.id,
        filePath: book.filePath,
        pageNumber: page,
      ),
      onEnhancedOcrRequested: (region) => _requestEnhancedOcr(book, region),
      onExplainRequested: _showExplainPlaceholder,
    );
  }

  void _toggleOcrAreaSelection() {
    if (!_isOcrSupported) return;
    setState(() => _isSelectingOcrArea = !_isSelectingOcrArea);
  }

  Future<void> _handleRegionOcr(Book book, OcrRegion region) async {
    if (!mounted) return;
    final page = _currentPageOrDefault();
    setState(() => _isSelectingOcrArea = false);
    _selectionCubit.runRegionOcr(
      bookId: book.id,
      filePath: book.filePath,
      pageNumber: page,
      region: region,
    );
    await showTextSelectionSheet(
      context,
      cubit: _selectionCubit,
      onRetry: () => _selectionCubit.runRegionOcr(
        bookId: book.id,
        filePath: book.filePath,
        pageNumber: page,
        region: region,
      ),
      onEnhancedOcrRequested: (nextRegion) =>
          _requestEnhancedOcr(book, nextRegion ?? region),
      onExplainRequested: _showExplainPlaceholder,
    );
  }

  Future<void> _requestEnhancedOcr(Book book, OcrRegion? region) async {
    final page = _currentPageOrDefault();
    final prepared = await _enhancedFlow.prepare(
      context: context,
      filePath: book.filePath,
      pageNumber: page,
      region: region,
    );
    if (prepared == null || !mounted) return;

    _selectionCubit.runEnhancedOcr(
      bookId: book.id,
      filePath: book.filePath,
      pageNumber: page,
      imagePng: prepared.imagePng,
      providerId: prepared.providerId,
      modelId: prepared.modelId,
      region: prepared.region,
      cancelToken: prepared.cancelToken,
    );
    await showTextSelectionSheet(
      context,
      cubit: _selectionCubit,
      onEnhancedOcrRequested: (nextRegion) =>
          _requestEnhancedOcr(book, nextRegion),
      onExplainRequested: _showExplainPlaceholder,
    );
  }

  void _showExplainPlaceholder() {
    if (!mounted) return;
    final snippet = _selectionCubit.currentPassageText.trim().replaceAll(
      '\n',
      ' ',
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'AI Explanation ready for "$snippet" (Connecting to AI Provider in Phase 3/4)',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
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

  Widget _viewerFor(PdfReaderLoaded state, bool isDark) {
    final book = state.book;
    final needsScrollRebuild =
        _cachedScrollDirection != null &&
        _cachedScrollDirection != state.scrollDirection;

    if (_cachedViewer != null &&
        _cachedBookId == book.id &&
        _cachedScrollDirection == state.scrollDirection) {
      return _cachedViewer!;
    }

    if (needsScrollRebuild) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pdfController.isReady) {
          _pdfController.invalidate();
          _pdfController.goToPage(pageNumber: _currentPageOrDefault());
        }
      });
    }

    _cachedBookId = book.id;
    _cachedScrollDirection = state.scrollDirection;

    final fileExists =
        book.filePath.isNotEmpty && File(book.filePath).existsSync();

    if (!fileExists) {
      _cachedViewer = _buildSamplePdfView(isDark, state);
      return _cachedViewer!;
    }

    final rawPage = state.currentPage > 0
        ? state.currentPage
        : state.progress.lastPage;
    final initialPage = rawPage < 1 ? 1 : rawPage;

    _cachedViewer = PdfViewer.file(
      book.filePath,
      key: ValueKey('${book.id}_${state.scrollDirection.name}'),
      controller: _pdfController,
      initialPageNumber: initialPage,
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
                _handleTextSelection(params.textSelectionDelegate, book);
              },
            ),
          );
          if (_isOcrSupported) {
            items.add(
              ContextMenuButtonItem(
                type: ContextMenuButtonType.custom,
                label: 'OCR This Page',
                onPressed: () {
                  params.dismissContextMenu();
                  _handlePageOcr(book);
                },
              ),
            );
            items.add(
              ContextMenuButtonItem(
                type: ContextMenuButtonType.custom,
                label: 'Select area for OCR',
                onPressed: () {
                  params.dismissContextMenu();
                  if (!mounted) return;
                  setState(() => _isSelectingOcrArea = true);
                },
              ),
            );
          }
        },
        onDocumentChanged: (document) {
          final pages = document?.pages.length ?? 1;
          _cubit.onDocumentLoaded(pages, initialPage);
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
    return _cachedViewer!;
  }

  Widget _buildSamplePdfView(bool isDark, PdfReaderLoaded state) {
    final colors = Theme.of(context).colorScheme;
    final initial = (state.currentPage - 1).clamp(0, 14);
    return PageView.builder(
      scrollDirection: state.scrollDirection,
      itemCount: 15,
      controller: PageController(initialPage: initial),
      onPageChanged: (page) => _cubit.onPageChanged(page + 1),
      itemBuilder: (context, index) {
        final pageNum = index + 1;
        return Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 80),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              boxShadow: AppShadows.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      state.book.title,
                      style: AppText.bodySm.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      'Page $pageNum',
                      style: AppText.labelSm.copyWith(color: colors.primary),
                    ),
                  ],
                ),
                const Divider(height: 32),
                Text(
                  'Sample Preview',
                  style: AppText.titleMd.copyWith(color: colors.onSurface),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: Text(
                    'The PDF file could not be rendered directly on this target.',
                    style: AppText.bodyMd.copyWith(color: colors.onSurface),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleBack() async {
    await _cubit.flushProgress();
    if (mounted) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocProvider.value(
      value: _cubit,
      child: BlocBuilder<PdfReaderCubit, PdfReaderState>(
        builder: (context, state) {
          if (state is PdfReaderLoading) {
            return Scaffold(
              backgroundColor: colors.surface,
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: colors.primary),
                    const SizedBox(height: Space.lg),
                    Text(
                      'Loading document…',
                      style: AppText.bodyMd.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is PdfReaderError) {
            return Scaffold(
              backgroundColor: colors.surface,
              appBar: AppBar(
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => context.pop(),
                ),
                title: const Text('Error Opening Document'),
              ),
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(Space.xl),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        state.isMissingFile
                            ? Icons.file_present_outlined
                            : Icons.error_outline,
                        size: 64,
                        color: colors.error,
                      ),
                      const SizedBox(height: Space.lg),
                      Text(
                        state.isMissingFile
                            ? 'Missing Document File'
                            : 'Unable to Open Document',
                        style: AppText.headlineMd.copyWith(
                          color: colors.onSurface,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: Space.sm),
                      Text(
                        state.message,
                        style: AppText.bodyMd.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: Space.xl),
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
            Widget viewerWidget = _viewerFor(state, isDark);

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

            final actions = buildReaderActions(
              readingMode: state.readingMode,
              scrollDirection: state.scrollDirection,
              isBookmarked: _isBookmarked,
              isOcrSupported: _isOcrSupported,
              isOcrAreaSelection: _isSelectingOcrArea,
              onOpenTone: () => showReadingToneSheet(
                context,
                currentMode: state.readingMode,
                onSelectMode: _cubit.setReadingMode,
              ),
              onRunOcr: () => _handlePageOcr(book),
              onSelectOcrArea: _toggleOcrAreaSelection,
              onToggleBookmark: () {
                setState(() => _isBookmarked = !_isBookmarked);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      _isBookmarked ? 'Page bookmarked' : 'Bookmark removed',
                    ),
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
              onToggleScrollDirection: _cubit.toggleScrollDirection,
              onToggleFullScreen: _cubit.toggleFullScreen,
            );

            return Scaffold(
              key: _scaffoldKey,
              backgroundColor: state.readingMode == PdfReadingMode.oledDark
                  ? AppColors.toneOledBg
                  : colors.surface,
              endDrawer: ReaderMenuDrawer(
                bookTitle: book.title,
                totalPages: state.totalPages,
                actions: actions,
              ),
              body: Stack(
                fit: StackFit.expand,
                children: [
                  TapToToggle(
                    onTap: _cubit.toggleControls,
                    child: RepaintBoundary(child: viewerWidget),
                  ),
                  if (_isSelectingOcrArea && _isOcrSupported)
                    Positioned.fill(
                      child: RegionSelectionOverlay(
                        controller: _pdfController,
                        pageNumber: _currentPageOrDefault(),
                        onRun: (region) => _handleRegionOcr(book, region),
                        onCancel: () {
                          if (!mounted) return;
                          setState(() => _isSelectingOcrArea = false);
                        },
                      ),
                    ),
                  PdfControlsOverlay(
                    book: book,
                    state: state,
                    actions: actions,
                    onToggleScrollDirection: _cubit.toggleScrollDirection,
                    onPageSelected: (page) {
                      _cubit.onPageChanged(page);
                      _goToPage(page);
                    },
                    onBack: _handleBack,
                    onOpenMenu: () =>
                        _scaffoldKey.currentState?.openEndDrawer(),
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
