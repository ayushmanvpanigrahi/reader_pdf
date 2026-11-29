import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../ocr/domain/models/ocr_capabilities.dart';
import '../../../ocr/domain/models/ocr_region.dart';
import '../../domain/clipboard_port.dart';
import '../cubit/text_selection_cubit.dart';
import '../cubit/text_selection_state.dart';
import 'context_viewer.dart';
import 'passage_editor.dart';
import 'surrounding_context_panel.dart';

enum _SheetMenuAction { rescan, auto, latin, devanagari, enhanced }

/// OCR-6 callback. The reader screen owns consent, rendering, and provider
/// selection; the sheet only requests the action.
typedef EnhancedOcrRequestCallback = Future<void> Function(OcrRegion? region);

Future<void> showTextSelectionSheet(
  BuildContext context, {
  required TextSelectionCubit cubit,
  ClipboardPort clipboard = const SystemClipboardPort(),
  VoidCallback? onExplainRequested,
  VoidCallback? onRetry,
  EnhancedOcrRequestCallback? onEnhancedOcrRequested,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: Theme.of(context).colorScheme.surface,
    constraints: const BoxConstraints(maxWidth: 640),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
    ),
    builder: (_) => BlocProvider<TextSelectionCubit>.value(
      value: cubit,
      child: TextSelectionSheet(
        cubit: cubit,
        clipboard: clipboard,
        onExplainRequested: onExplainRequested,
        onRetry: onRetry,
        onEnhancedOcrRequested: onEnhancedOcrRequested,
      ),
    ),
  );
}

class TextSelectionSheet extends StatefulWidget {
  const TextSelectionSheet({
    super.key,
    required this.cubit,
    this.clipboard = const SystemClipboardPort(),
    this.onExplainRequested,
    this.onRetry,
    this.onEnhancedOcrRequested,
  });

  final TextSelectionCubit cubit;
  final ClipboardPort clipboard;
  final VoidCallback? onExplainRequested;
  final VoidCallback? onRetry;
  final EnhancedOcrRequestCallback? onEnhancedOcrRequested;

  static Future<void> show(
    BuildContext context, {
    required TextSelectionCubit cubit,
    ClipboardPort clipboard = const SystemClipboardPort(),
    VoidCallback? onExplainRequested,
    VoidCallback? onRetry,
    EnhancedOcrRequestCallback? onEnhancedOcrRequested,
  }) => showTextSelectionSheet(
    context,
    cubit: cubit,
    clipboard: clipboard,
    onExplainRequested: onExplainRequested,
    onRetry: onRetry,
    onEnhancedOcrRequested: onEnhancedOcrRequested,
  );

  @override
  State<TextSelectionSheet> createState() => _TextSelectionSheetState();
}

class _TextSelectionSheetState extends State<TextSelectionSheet> {
  late final TextEditingController _textController;
  late final FocusNode _focusNode;
  int _appliedRevision = -1;
  String? _clipboardError;

  @override
  void initState() {
    super.initState();
    final current = widget.cubit.state;
    if (current is TextSelectionSuccess) {
      _appliedRevision = current.revision;
      _textController = TextEditingController(
        text: current.passage.selectedText,
      );
    } else {
      _textController = TextEditingController();
    }
    _focusNode = FocusNode();
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _syncControllerFromState(TextSelectionSuccess state) {
    final text = state.passage.selectedText;
    _appliedRevision = state.revision;
    _textController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _handleConvertToSingleLine() {
    final sel = _textController.selection;
    final hasRange =
        sel.isValid &&
        !sel.isCollapsed &&
        sel.start >= 0 &&
        sel.end > sel.start;
    widget.cubit.convertToSingleLine(
      selectionStart: hasRange ? sel.start : null,
      selectionEnd: hasRange ? sel.end : null,
    );
  }

  Future<void> _startEnhanced(OcrRegion? region) async {
    final callback = widget.onEnhancedOcrRequested;
    if (callback == null) return;
    if (mounted) Navigator.of(context).maybePop();
    await callback(region);
  }

  OcrRegion? _enhancedRetryRegion(TextSelectionState state) {
    final fromSuccess = state is TextSelectionSuccess
        ? state.passage.region
        : null;
    if (fromSuccess != null) return fromSuccess;
    return widget.cubit.lastEnhancedRequest?.region;
  }

  bool get _isEnhancedResult =>
      widget.cubit.state is TextSelectionSuccess &&
      (widget.cubit.state as TextSelectionSuccess).passage.ocrMode ==
          OcrScriptMode.enhancedCloud;

  VoidCallback? _enhancedRetry(TextSelectionState state) {
    if (widget.onEnhancedOcrRequested == null) return null;
    final isEnhanced = switch (state) {
      TextSelectionError(:final ocrMode) =>
        ocrMode == OcrScriptMode.enhancedCloud,
      TextSelectionEmpty(:final ocrMode) =>
        ocrMode == OcrScriptMode.enhancedCloud,
      _ => false,
    };
    if (!isEnhanced) return null;
    return () => unawaited(_startEnhanced(_enhancedRetryRegion(state)));
  }

  void _handleMenuAction(_SheetMenuAction action) {
    final current = widget.cubit.state;
    final currentRegion = current is TextSelectionSuccess
        ? current.passage.region
        : null;
    switch (action) {
      case _SheetMenuAction.rescan:
        if (_isEnhancedResult) {
          unawaited(_startEnhanced(currentRegion));
        } else {
          widget.cubit.rescanOcr();
        }
      case _SheetMenuAction.auto:
        widget.cubit.setOcrMode(OcrScriptMode.auto);
      case _SheetMenuAction.latin:
        widget.cubit.setOcrMode(OcrScriptMode.latin);
      case _SheetMenuAction.devanagari:
        widget.cubit.setOcrMode(OcrScriptMode.devanagari);
      case _SheetMenuAction.enhanced:
        unawaited(_startEnhanced(currentRegion));
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final maxHeight = math.max(
      240.0,
      (media.size.height - media.padding.top) * 0.92 - media.viewInsets.bottom,
    );

    return BlocListener<TextSelectionCubit, TextSelectionState>(
      bloc: widget.cubit,
      listenWhen: (prev, curr) =>
          curr is TextSelectionSuccess && curr.revision != _appliedRevision,
      listener: (context, state) {
        if (state is TextSelectionSuccess) {
          _syncControllerFromState(state);
        }
      },
      child: BlocBuilder<TextSelectionCubit, TextSelectionState>(
        bloc: widget.cubit,
        builder: (context, state) {
          return Padding(
            padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SheetHandle(),
                  _SheetHeader(
                    state: state,
                    selectedMode: widget.cubit.selectedOcrMode,
                    detectedLanguages: state is TextSelectionSuccess
                        ? state.detectedLanguages
                        : const <String>{},
                    isRegion:
                        state is TextSelectionSuccess &&
                        state.passage.region != null,
                    providerId: state is TextSelectionSuccess
                        ? state.passage.providerId
                        : null,
                    modelId: state is TextSelectionSuccess
                        ? state.passage.modelId
                        : null,
                    canRescan: widget.cubit.canRescan,
                    canUseEnhanced: widget.onEnhancedOcrRequested != null,
                    onMenuSelected: _handleMenuAction,
                    onClose: () => Navigator.of(context).pop(),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(
                        Space.lg,
                        Space.sm,
                        Space.lg,
                        Space.lg,
                      ),
                      child: _buildBody(context, state, maxHeight),
                    ),
                  ),
                  _SheetActionBar(
                    state: state,
                    clipboardError: _clipboardError,
                    onCopy: () async {
                      final text = widget.cubit.currentPassageText;
                      await widget.clipboard.setText(text);
                      if (mounted && _clipboardError != null) {
                        setState(() => _clipboardError = null);
                      }
                    },
                    onCopyError: (_) {
                      if (mounted) {
                        setState(
                          () =>
                              _clipboardError = 'Could not copy to clipboard.',
                        );
                      }
                    },
                    onExplain: () {
                      Navigator.of(context).pop();
                      widget.onExplainRequested?.call();
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    TextSelectionState state,
    double maxHeight,
  ) {
    final colors = Theme.of(context).colorScheme;

    if (state is TextSelectionLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.xl),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: colors.primary),
              const SizedBox(height: Space.lg),
              Text(
                state.message,
                textAlign: TextAlign.center,
                style: AppText.bodyMd.copyWith(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: Space.md),
              TextButton(
                onPressed: () => widget.cubit.cancelActiveOperation(
                  pageNumber: state.pageNumber ?? 1,
                  isOcr: state.isOcr,
                ),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      );
    }

    if (state is TextSelectionEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.find_in_page_outlined,
              size: 40,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: Space.md),
            Text(
              state.message,
              textAlign: TextAlign.center,
              style: AppText.bodyMd.copyWith(color: colors.onSurface),
            ),
            const SizedBox(height: Space.lg),
            Wrap(
              spacing: Space.sm,
              runSpacing: Space.sm,
              alignment: WrapAlignment.center,
              children: [
                if ((_enhancedRetry(state) ?? widget.onRetry) != null)
                  OutlinedButton(
                    onPressed: _enhancedRetry(state) ?? widget.onRetry,
                    child: const Text('Retry'),
                  ),
                FilledButton(
                  onPressed: () {
                    widget.cubit.enterManualEntry(
                      bookId: state.bookId,
                      pageNumber: state.pageNumber,
                      isOcr: state.isOcr,
                    );
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) _focusNode.requestFocus();
                    });
                  },
                  child: const Text('Type text manually'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (state is TextSelectionError) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 40, color: colors.error),
            const SizedBox(height: Space.md),
            Text(
              state.message,
              textAlign: TextAlign.center,
              style: AppText.bodyMd.copyWith(color: colors.onSurface),
            ),
            const SizedBox(height: Space.md),
            Text(
              state.isUnsupportedPlatform
                  ? 'Try another OCR language from the ⋮ menu, or enter the text manually.'
                  : 'You can retry or enter the text manually.',
              textAlign: TextAlign.center,
              style: AppText.bodySm.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: Space.lg),
            Wrap(
              spacing: Space.sm,
              runSpacing: Space.sm,
              alignment: WrapAlignment.center,
              children: [
                if (_enhancedRetry(state) != null ||
                    (!state.isUnsupportedPlatform && widget.onRetry != null))
                  OutlinedButton(
                    onPressed:
                        _enhancedRetry(state) ??
                        (state.isUnsupportedPlatform ? null : widget.onRetry),
                    child: const Text('Retry'),
                  ),
                FilledButton(
                  onPressed: () {
                    widget.cubit.enterManualEntry(
                      bookId: state.bookId ?? '',
                      pageNumber: state.pageNumber ?? 1,
                      isOcr: state.isOcr,
                    );
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) _focusNode.requestFocus();
                    });
                  },
                  child: const Text('Type manually'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (state is TextSelectionSuccess) {
      final passageText = state.passage.selectedText;
      final contextText = state.passage.surroundingContext?.trim();
      final hasContext = contextText != null && contextText.isNotEmpty;
      final previousOnDevice = widget.cubit.previousPassageText;
      final showComparison =
          state.passage.ocrMode == OcrScriptMode.enhancedCloud &&
          previousOnDevice != null &&
          previousOnDevice.trim().isNotEmpty &&
          previousOnDevice != passageText;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (state.notes.isNotEmpty)
            _NotesBanner(
              notes: state.notes,
              onRunOcr: !state.passage.isOcr && widget.cubit.canRescan
                  ? () => widget.cubit.rescanOcr()
                  : null,
            ),
          if (showComparison)
            _OnDeviceComparisonCard(
              previousText: previousOnDevice,
              onUse: () => widget.cubit.setPassageFromContext(previousOnDevice),
            ),
          PassageEditor(
            text: passageText,
            controller: _textController,
            focusNode: _focusNode,
            editMode: state.editMode,
            canUndo: state.canUndo,
            onToggleEdit: () {
              final next = !state.editMode;
              widget.cubit.setEditMode(next);
              if (next) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _focusNode.requestFocus();
                });
              } else {
                _focusNode.unfocus();
              }
            },
            onEnterEditMode: () {
              widget.cubit.setEditMode(true);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _focusNode.requestFocus();
              });
            },
            onChanged: widget.cubit.updateText,
            onConvertToSingleLine: _handleConvertToSingleLine,
            onCleanupDevanagari: widget.cubit.cleanupDevanagariPunctuation,
            onUndo: widget.cubit.undo,
          ),
          if (hasContext) ...[
            const SizedBox(height: Space.md),
            SurroundingContextPanel(
              contextText: contextText,
              expanded: state.contextExpanded,
              maxSheetHeight: maxHeight,
              onToggleExpanded: widget.cubit.toggleContext,
              onExpandFullScreen: () => showContextViewer(
                context,
                pageNumber: state.passage.pageNumber,
                contextText: contextText,
                clipboard: widget.clipboard,
                onUseAsPassage: widget.cubit.setPassageFromContext,
              ),
              onUseAsPassage: widget.cubit.setPassageFromContext,
            ),
          ],
        ],
      );
    }

    return const SizedBox.shrink();
  }
}

/// Shows the prior on-device result next to an AI transcription so the user
/// can compare without leaving the sheet (OCR-6 §9).
class _OnDeviceComparisonCard extends StatelessWidget {
  const _OnDeviceComparisonCard({
    required this.previousText,
    required this.onUse,
  });

  final String previousText;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: Space.sm),
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(Radii.md),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.phone_android_outlined,
                size: ControlSize.iconSm,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Text(
                  'On-device result (for comparison)',
                  style: AppText.titleSm.copyWith(color: colors.onSurface),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.xs),
          Text(
            previousText.replaceAll('\n', ' '),
            style: AppText.bodySm.copyWith(color: colors.onSurfaceVariant),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onUse,
              child: const Text('Use this instead'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Explains why OCR was used or suggested (OCR-4 quality gate).
class _NotesBanner extends StatelessWidget {
  const _NotesBanner({required this.notes, this.onRunOcr});

  final List<String> notes;
  final VoidCallback? onRunOcr;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: Space.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: Space.md,
        vertical: Space.sm,
      ),
      decoration: BoxDecoration(
        color: colors.tertiaryContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.info_outline,
                  size: ControlSize.iconSm,
                  color: colors.onTertiaryContainer,
                ),
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Text(
                  notes.join(' '),
                  style: AppText.bodySm.copyWith(
                    color: colors.onTertiaryContainer,
                  ),
                ),
              ),
            ],
          ),
          if (onRunOcr != null) ...[
            const SizedBox(height: Space.xs),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onRunOcr,
                icon: const Icon(Icons.document_scanner_outlined),
                label: const Text('Run OCR'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({
    required this.state,
    required this.selectedMode,
    required this.detectedLanguages,
    required this.isRegion,
    required this.providerId,
    required this.modelId,
    required this.canRescan,
    required this.canUseEnhanced,
    required this.onMenuSelected,
    required this.onClose,
  });

  final TextSelectionState state;
  final OcrScriptMode selectedMode;
  final Set<String> detectedLanguages;
  final bool isRegion;
  final String? providerId;
  final String? modelId;
  final bool canRescan;
  final bool canUseEnhanced;
  final ValueChanged<_SheetMenuAction> onMenuSelected;
  final VoidCallback onClose;

  bool get _isOcr => switch (state) {
    TextSelectionLoading(:final isOcr) => isOcr,
    TextSelectionEmpty(:final isOcr) => isOcr,
    TextSelectionError(:final isOcr) => isOcr,
    TextSelectionSuccess(:final passage) => passage.isOcr,
    _ => false,
  };

  OcrScriptMode get _chipMode => switch (state) {
    TextSelectionLoading(:final ocrMode) => ocrMode,
    TextSelectionEmpty(:final ocrMode) => ocrMode,
    TextSelectionError(:final ocrMode) => ocrMode,
    TextSelectionSuccess(:final ocrMode) => ocrMode,
    _ => selectedMode,
  };

  _SheetMenuAction get _selectedAction => switch (selectedMode) {
    OcrScriptMode.auto => _SheetMenuAction.auto,
    OcrScriptMode.latin => _SheetMenuAction.latin,
    OcrScriptMode.devanagari => _SheetMenuAction.devanagari,
    OcrScriptMode.enhancedCloud => _SheetMenuAction.enhanced,
  };

  String _unavailableReason(OcrScriptMode mode) {
    if (kIsWeb) return 'Not available on web';
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return 'Not available on iOS';
    }
    return 'Not available on this device';
  }

  PopupMenuItem<_SheetMenuAction> _item({
    required _SheetMenuAction value,
    required String label,
    required IconData icon,
    bool enabled = true,
    String? reason,
  }) {
    return PopupMenuItem<_SheetMenuAction>(
      value: value,
      enabled: enabled,
      height: ControlSize.minTouchTarget,
      child: Builder(
        builder: (menuContext) {
          final colors = Theme.of(menuContext).colorScheme;
          final textColor = enabled
              ? colors.onSurface
              : colors.onSurfaceVariant.withValues(alpha: 0.7);
          return Row(
            children: [
              Icon(icon, size: ControlSize.iconSm, color: textColor),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Text(
                  reason == null ? label : '$label · $reason',
                  style: AppText.bodySm.copyWith(color: textColor),
                  maxLines: 2,
                ),
              ),
              if (value == _selectedAction && enabled)
                Icon(
                  Icons.check,
                  size: ControlSize.iconSm,
                  color: colors.primary,
                ),
            ],
          );
        },
      ),
    );
  }

  List<PopupMenuEntry<_SheetMenuAction>> _menuItems(BuildContext context) {
    final autoEnabled = OcrCapabilities.supportsModeOnDevice(
      OcrScriptMode.auto,
    );
    final latinEnabled = OcrCapabilities.supportsModeOnDevice(
      OcrScriptMode.latin,
    );
    final devaEnabled = OcrCapabilities.supportsModeOnDevice(
      OcrScriptMode.devanagari,
    );

    return <PopupMenuEntry<_SheetMenuAction>>[
      _item(
        value: _SheetMenuAction.rescan,
        label: 'Re-scan page',
        icon: Icons.replay,
        enabled: canRescan,
        reason: canRescan ? null : 'No OCR page yet',
      ),
      const PopupMenuDivider(),
      _item(
        value: _SheetMenuAction.auto,
        label: 'Auto (Latin + Devanagari)',
        icon: Icons.auto_mode,
        enabled: autoEnabled,
        reason: autoEnabled ? null : _unavailableReason(OcrScriptMode.auto),
      ),
      _item(
        value: _SheetMenuAction.latin,
        label: 'English / Latin only',
        icon: Icons.translate,
        enabled: latinEnabled,
        reason: latinEnabled ? null : _unavailableReason(OcrScriptMode.latin),
      ),
      _item(
        value: _SheetMenuAction.devanagari,
        label: 'Hindi · Marathi · Sanskrit',
        icon: Icons.language,
        enabled: devaEnabled,
        reason: devaEnabled
            ? null
            : _unavailableReason(OcrScriptMode.devanagari),
      ),
      const PopupMenuDivider(),
      _item(
        value: _SheetMenuAction.enhanced,
        label: 'Enhanced (cloud)',
        icon: Icons.cloud_outlined,
        enabled: canUseEnhanced,
        reason: canUseEnhanced ? null : 'No vision provider configured',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final title = switch (state) {
      TextSelectionSuccess(:final passage)
          when passage.ocrMode == OcrScriptMode.enhancedCloud =>
        'AI Transcription',
      _ => _isOcr ? 'Scanned Page OCR' : 'Selected Text',
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.lg,
        Space.xs,
        Space.xs,
        Space.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _isOcr
                    ? Icons.document_scanner_outlined
                    : Icons.format_quote_rounded,
                size: ControlSize.iconLg,
                color: colors.primary,
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Text(
                  title,
                  style: AppText.titleMd.copyWith(color: colors.onSurface),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (_isOcr)
                FolioPopupMenu<_SheetMenuAction>(
                  semanticLabel: 'OCR language and re-scan options',
                  items: _menuItems(context),
                  onSelected: onMenuSelected,
                  // PopupMenuButton supplies the tap gesture and semantics;
                  // this trigger is purely visual so it must not consume them.
                  child: SizedBox(
                    width: ControlSize.minTouchTarget,
                    height: ControlSize.minTouchTarget,
                    child: Center(
                      child: Material(
                        color: colors.surfaceContainerHigh,
                        surfaceTintColor: colors.surfaceTint,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: SizedBox(
                          width: ControlSize.iconButtonVisual,
                          height: ControlSize.iconButtonVisual,
                          child: Icon(
                            Icons.more_vert,
                            size: ControlSize.iconSm,
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              FolioIconButton(
                icon: Icons.close,
                semanticLabel: 'Close',
                onPressed: onClose,
              ),
            ],
          ),
          if (_isOcr) ...[
            const SizedBox(height: Space.xs),
            Padding(
              padding: const EdgeInsets.only(
                left: ControlSize.iconLg + Space.sm,
              ),
              child: SourceChip(
                isOcr: true,
                ocrMode: _chipMode,
                detectedLanguages: detectedLanguages,
                isRegion: isRegion,
                providerId: providerId,
                modelId: modelId,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SheetActionBar extends StatelessWidget {
  const _SheetActionBar({
    required this.state,
    required this.clipboardError,
    required this.onCopy,
    required this.onCopyError,
    required this.onExplain,
  });

  final TextSelectionState state;
  final String? clipboardError;
  final Future<void> Function() onCopy;
  final ValueChanged<Object> onCopyError;
  final VoidCallback onExplain;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final current = state;
    final hasText =
        current is TextSelectionSuccess &&
        current.passage.selectedText.trim().isNotEmpty;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          Space.lg,
          Space.md,
          Space.lg,
          Space.md,
        ),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: colors.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (clipboardError != null) ...[
              Text(
                clipboardError!,
                style: AppText.bodySm.copyWith(color: colors.error),
              ),
              const SizedBox(height: Space.xs),
            ],
            Row(
              children: [
                InlineCopyButton(
                  enabled: hasText,
                  onCopy: onCopy,
                  onError: onCopyError,
                ),
                const SizedBox(width: Space.md),
                Expanded(
                  child: _AiExplainButton(
                    enabled: hasText,
                    onPressed: onExplain,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AiExplainButton extends StatelessWidget {
  const _AiExplainButton({required this.enabled, required this.onPressed});

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      enabled: enabled,
      label: 'Explain with AI',
      child: Material(
        color: AppColors.transparent,
        borderRadius: BorderRadius.circular(Radii.full),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.full),
            gradient: enabled
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.aiGradientStart,
                      AppColors.aiGradientEnd,
                    ],
                  )
                : null,
            color: enabled ? null : colors.onSurface.withValues(alpha: 0.12),
          ),
          child: InkWell(
            onTap: enabled ? onPressed : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.lg,
                  vertical: Space.md,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      size: ControlSize.iconMd,
                      color: enabled
                          ? AppColors.aiGradientForeground
                          : colors.onSurface.withValues(alpha: 0.38),
                    ),
                    const SizedBox(width: Space.sm),
                    Flexible(
                      child: Text(
                        'Explain with AI',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.labelLg.copyWith(
                          color: enabled
                              ? AppColors.aiGradientForeground
                              : colors.onSurface.withValues(alpha: 0.38),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
