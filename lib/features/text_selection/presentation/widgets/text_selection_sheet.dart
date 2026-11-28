import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design_system/design_system.dart';
import '../../domain/clipboard_port.dart';
import '../cubit/text_selection_cubit.dart';
import '../cubit/text_selection_state.dart';
import 'context_viewer.dart';
import 'passage_editor.dart';
import 'surrounding_context_panel.dart';

Future<void> showTextSelectionSheet(
  BuildContext context, {
  required TextSelectionCubit cubit,
  ClipboardPort clipboard = const SystemClipboardPort(),
  VoidCallback? onExplainRequested,
  VoidCallback? onRetry,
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
  });

  final TextSelectionCubit cubit;
  final ClipboardPort clipboard;
  final VoidCallback? onExplainRequested;
  final VoidCallback? onRetry;

  static Future<void> show(
    BuildContext context, {
    required TextSelectionCubit cubit,
    ClipboardPort clipboard = const SystemClipboardPort(),
    VoidCallback? onExplainRequested,
    VoidCallback? onRetry,
  }) => showTextSelectionSheet(
    context,
    cubit: cubit,
    clipboard: clipboard,
    onExplainRequested: onExplainRequested,
    onRetry: onRetry,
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
                if (widget.onRetry != null)
                  OutlinedButton(
                    onPressed: widget.onRetry,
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
            if (!state.isUnsupportedPlatform && widget.onRetry != null) ...[
              const SizedBox(height: Space.lg),
              OutlinedButton(
                onPressed: widget.onRetry,
                child: const Text('Retry'),
              ),
            ],
          ],
        ),
      );
    }

    if (state is TextSelectionSuccess) {
      final passageText = state.passage.selectedText;
      final contextText = state.passage.surroundingContext?.trim();
      final hasContext = contextText != null && contextText.isNotEmpty;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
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

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.state, required this.onClose});

  final TextSelectionState state;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final bool isOcr = switch (state) {
      TextSelectionLoading(:final isOcr) => isOcr,
      TextSelectionEmpty(:final isOcr) => isOcr,
      TextSelectionError(:final isOcr) => isOcr,
      TextSelectionSuccess(:final passage) => passage.isOcr,
      _ => false,
    };
    final title = isOcr ? 'Scanned Page OCR' : 'Selected Text';

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.lg,
        Space.xs,
        Space.xs,
        Space.xs,
      ),
      child: Row(
        children: [
          Icon(
            isOcr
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
          if (state is TextSelectionSuccess ||
              state is TextSelectionLoading) ...[
            const SizedBox(width: Space.sm),
            SourceChip(isOcr: isOcr),
          ],
          FolioIconButton(
            icon: Icons.close,
            semanticLabel: 'Close',
            onPressed: onClose,
          ),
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
