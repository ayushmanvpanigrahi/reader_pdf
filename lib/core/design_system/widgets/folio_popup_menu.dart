import 'package:material_ui/material_ui.dart';

import '../app_colors.dart';
import '../app_text.dart';
import '../app_tokens.dart';

/// Styled popup menu used for the search overflow and card ⋮ menus (UI_00 §7).
class FolioPopupMenu<T> extends StatelessWidget {
  const FolioPopupMenu({
    super.key,
    required this.child,
    required this.items,
    this.onSelected,
    this.semanticLabel,
  });

  final Widget child;
  final List<PopupMenuEntry<T>> items;
  final ValueChanged<T>? onSelected;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hairline = colors.outlineVariant.withValues(alpha: 0.4);

    return Semantics(
      label: semanticLabel,
      child: PopupMenuButton<T>(
        onSelected: onSelected,
        itemBuilder: (context) => items,
        color: colors.surfaceContainerHighest,
        surfaceTintColor: AppColors.transparent,
        shadowColor: AppColors.shadow,
        elevation: 8,
        padding: EdgeInsets.zero,
        menuPadding: const EdgeInsets.symmetric(vertical: Space.xs),
        constraints: const BoxConstraints(minWidth: 180, maxWidth: 280),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          side: BorderSide(color: hairline),
        ),
        child: child,
      ),
    );
  }
}

PopupMenuItem<T> folioPopupMenuItem<T>({
  required T value,
  required String label,
  IconData? icon,
  bool destructive = false,
}) {
  return PopupMenuItem<T>(
    value: value,
    height: ControlSize.minTouchTarget,
    child: Builder(
      builder: (context) {
        final colors = Theme.of(context).colorScheme;
        final color = destructive ? colors.error : colors.onSurface;
        return Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: ControlSize.iconSm, color: color),
              const SizedBox(width: Space.sm),
            ],
            Expanded(
              child: Text(label, style: AppText.bodySm.copyWith(color: color)),
            ),
          ],
        );
      },
    ),
  );
}

const PopupMenuDivider folioPopupDivider = PopupMenuDivider();
