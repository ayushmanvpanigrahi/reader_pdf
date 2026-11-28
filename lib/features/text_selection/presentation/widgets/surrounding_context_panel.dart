import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design_system/design_system.dart';

/// Collapsible, independently scrollable, selectable surrounding context panel
/// (UI_03 §6.4).
class SurroundingContextPanel extends StatefulWidget {
  const SurroundingContextPanel({
    super.key,
    required this.contextText,
    required this.expanded,
    required this.maxSheetHeight,
    required this.onToggleExpanded,
    required this.onExpandFullScreen,
    required this.onUseAsPassage,
  });

  final String contextText;
  final bool expanded;
  final double maxSheetHeight;
  final VoidCallback onToggleExpanded;
  final VoidCallback onExpandFullScreen;
  final ValueChanged<String> onUseAsPassage;

  @override
  State<SurroundingContextPanel> createState() =>
      _SurroundingContextPanelState();
}

class _SurroundingContextPanelState extends State<SurroundingContextPanel> {
  String _selectedText = '';

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final panelMaxHeight = math.min(260.0, widget.maxSheetHeight * 0.4);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: widget.onToggleExpanded,
                borderRadius: BorderRadius.circular(Radii.sm),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: ControlSize.minTouchTarget,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        widget.expanded
                            ? Icons.expand_less
                            : Icons.expand_more,
                        size: ControlSize.iconMd,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: Space.xs),
                      Expanded(
                        child: Text(
                          'Surrounding Context',
                          style: AppText.labelLg.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            FolioIconButton(
              icon: Icons.open_in_full,
              semanticLabel: 'Expand surrounding context',
              onPressed: widget.onExpandFullScreen,
            ),
          ],
        ),
        if (widget.expanded) ...[
          const SizedBox(height: Space.xs),
          Container(
            constraints: BoxConstraints(maxHeight: math.max(96.0, panelMaxHeight)),
            padding: const EdgeInsets.all(Space.lg),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(Radii.lg),
            ),
            child: Scrollbar(
              child: SingleChildScrollView(
                primary: false,
                physics: const ClampingScrollPhysics(),
                child: SelectionArea(
                  onSelectionChanged: (SelectedContent? content) {
                    _selectedText = content?.plainText ?? '';
                  },
                  contextMenuBuilder: (context, selectableRegionState) {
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
                              widget.onUseAsPassage(selected);
                            },
                          ),
                      ],
                    );
                  },
                  child: Text(
                    widget.contextText,
                    style: AppText.bodyMd.copyWith(
                      fontStyle: FontStyle.italic,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
