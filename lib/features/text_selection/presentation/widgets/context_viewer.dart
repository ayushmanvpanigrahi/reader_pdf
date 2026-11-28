import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design_system/design_system.dart';
import '../../domain/clipboard_port.dart';

/// Opens the full-screen selectable context viewer dialog (UI_03 §7).
Future<void> showContextViewer(
  BuildContext context, {
  required int pageNumber,
  required String contextText,
  required ClipboardPort clipboard,
  required ValueChanged<String> onUseAsPassage,
}) {
  return showDialog<void>(
    context: context,
    useSafeArea: true,
    builder: (_) => ContextViewerDialog(
      pageNumber: pageNumber,
      contextText: contextText,
      clipboard: clipboard,
      onUseAsPassage: onUseAsPassage,
    ),
  );
}

class ContextViewerDialog extends StatefulWidget {
  const ContextViewerDialog({
    super.key,
    required this.pageNumber,
    required this.contextText,
    required this.clipboard,
    required this.onUseAsPassage,
  });

  final int pageNumber;
  final String contextText;
  final ClipboardPort clipboard;
  final ValueChanged<String> onUseAsPassage;

  @override
  State<ContextViewerDialog> createState() => _ContextViewerDialogState();
}

class _ContextViewerDialogState extends State<ContextViewerDialog> {
  String _selectedText = '';
  bool _copiedAll = false;
  String? _copyError;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  Future<void> _copyAll() async {
    try {
      await widget.clipboard.setText(widget.contextText);
      if (!mounted) return;
      _resetTimer?.cancel();
      setState(() {
        _copiedAll = true;
        _copyError = null;
      });
      _resetTimer = Timer(const Duration(milliseconds: 1500), () {
        if (mounted) setState(() => _copiedAll = false);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _copyError = 'Could not copy to clipboard.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Dialog.fullscreen(
      backgroundColor: colors.surface,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.lg,
                Space.sm,
                Space.xs,
                Space.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Surrounding context · Page ${widget.pageNumber}',
                      style: AppText.titleMd.copyWith(color: colors.onSurface),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  FolioIconButton(
                    icon: Icons.close,
                    semanticLabel: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Divider(
              height: 1,
              color: colors.outlineVariant.withValues(alpha: 0.4),
            ),
            Expanded(
              child: Scrollbar(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(Space.lg),
                  child: SelectionArea(
                    onSelectionChanged: (SelectedContent? content) {
                      _selectedText = content?.plainText ?? '';
                    },
                    contextMenuBuilder: (menuContext, selectableRegionState) {
                      final selected = _selectedText.trim();
                      return AdaptiveTextSelectionToolbar.buttonItems(
                        anchors: selectableRegionState.contextMenuAnchors,
                        buttonItems: <ContextMenuButtonItem>[
                          ...selectableRegionState.contextMenuButtonItems,
                          if (selected.isNotEmpty)
                            ContextMenuButtonItem(
                              label: 'Use as passage',
                              onPressed: () {
                                selectableRegionState.hideToolbar();
                                Navigator.of(context).pop();
                                widget.onUseAsPassage(selected);
                              },
                            ),
                        ],
                      );
                    },
                    child: Text(
                      widget.contextText,
                      style: AppText.bodyMd.copyWith(
                        color: colors.onSurface,
                        height: 1.6,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_copyError != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.lg,
                  vertical: Space.xs,
                ),
                child: Text(
                  _copyError!,
                  style: AppText.bodySm.copyWith(color: colors.error),
                ),
              ),
            Container(
              padding: const EdgeInsets.fromLTRB(
                Space.lg,
                Space.md,
                Space.lg,
                Space.md,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                border: Border(
                  top: BorderSide(
                    color: colors.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, ControlSize.minTouchTarget),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Radii.full),
                        ),
                      ),
                      child: const Text('Close'),
                    ),
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: widget.contextText.isEmpty ? null : _copyAll,
                      icon: Icon(
                        _copiedAll ? Icons.check : Icons.content_copy_outlined,
                        size: ControlSize.iconMd,
                      ),
                      label: Text(_copiedAll ? 'Copied' : 'Copy All'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, ControlSize.minTouchTarget),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Radii.full),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
