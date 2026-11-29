import 'package:material_ui/material_ui.dart';

import '../../../../core/design_system/design_system.dart';

/// Editable / selectable passage area with Edit toggle, Paragraph -> single line,
/// and Undo controls (UI_03 §6.3, §6.8).
class PassageEditor extends StatelessWidget {
  const PassageEditor({
    super.key,
    required this.text,
    required this.controller,
    required this.focusNode,
    required this.editMode,
    required this.canUndo,
    required this.onToggleEdit,
    required this.onEnterEditMode,
    required this.onChanged,
    required this.onConvertToSingleLine,
    required this.onUndo,
    this.onCleanupDevanagari,
  });

  final String text;
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool editMode;
  final bool canUndo;
  final VoidCallback onToggleEdit;
  final VoidCallback onEnterEditMode;
  final ValueChanged<String> onChanged;
  final VoidCallback onConvertToSingleLine;
  final VoidCallback onUndo;
  final VoidCallback? onCleanupDevanagari;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final showEditor = editMode || text.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Text(
              'Passage',
              style: AppText.labelLg.copyWith(color: colors.onSurfaceVariant),
            ),
            const Spacer(),
            if (canUndo)
              Padding(
                padding: const EdgeInsets.only(right: Space.xs),
                child: Semantics(
                  button: true,
                  label: 'Undo passage edit',
                  child: ActionChip(
                    avatar: Icon(
                      Icons.undo,
                      size: ControlSize.iconSm,
                      color: colors.primary,
                    ),
                    label: Text(
                      'Undo',
                      style: AppText.bodySm.copyWith(color: colors.primary),
                    ),
                    onPressed: onUndo,
                    visualDensity: VisualDensity.compact,
                    side: BorderSide(
                      color: colors.primary.withValues(alpha: 0.4),
                    ),
                    backgroundColor: colors.surfaceContainerHigh,
                  ),
                ),
              ),
            if (onCleanupDevanagari != null)
              IconButton(
                onPressed: text.isEmpty ? null : onCleanupDevanagari,
                tooltip: 'Clean Devanagari punctuation',
                icon: const Icon(Icons.auto_fix_high_outlined),
                iconSize: ControlSize.iconMd,
                constraints: const BoxConstraints(
                  minWidth: ControlSize.minTouchTarget,
                  minHeight: ControlSize.minTouchTarget,
                ),
              ),
            IconButton(
              onPressed: text.isEmpty ? null : onConvertToSingleLine,
              tooltip: 'Convert to single line',
              icon: const Icon(Icons.short_text),
              iconSize: ControlSize.iconMd,
              constraints: const BoxConstraints(
                minWidth: ControlSize.minTouchTarget,
                minHeight: ControlSize.minTouchTarget,
              ),
            ),
            IconButton(
              onPressed: onToggleEdit,
              tooltip: showEditor ? 'Done editing' : 'Edit passage',
              icon: Icon(showEditor ? Icons.check : Icons.edit_outlined),
              iconSize: ControlSize.iconMd,
              color: showEditor ? colors.primary : colors.onSurface,
              constraints: const BoxConstraints(
                minWidth: ControlSize.minTouchTarget,
                minHeight: ControlSize.minTouchTarget,
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.xs),
        Container(
          constraints: const BoxConstraints(minHeight: 72, maxHeight: 220),
          padding: const EdgeInsets.symmetric(
            horizontal: Space.md,
            vertical: Space.sm,
          ),
          decoration: BoxDecoration(
            color: colors.surfaceContainer,
            borderRadius: BorderRadius.circular(Radii.md),
            border: Border.all(
              color: showEditor
                  ? colors.primary.withValues(alpha: 0.6)
                  : colors.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
          child: showEditor
              ? SingleChildScrollView(
                  primary: false,
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    maxLines: null,
                    style: AppText.bodyMd.copyWith(color: colors.onSurface),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      hintText: 'Edit or enter passage text…',
                      hintStyle: AppText.bodyMd.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    onChanged: onChanged,
                  ),
                )
              : SingleChildScrollView(
                  primary: false,
                  child: SelectableText(
                    text,
                    onTap: onEnterEditMode,
                    style: AppText.bodyMd.copyWith(color: colors.onSurface),
                  ),
                ),
        ),
      ],
    );
  }
}
