import 'package:material_ui/material_ui.dart';

import '../app_text.dart';
import '../app_tokens.dart';

/// Pill search field with a 48 dp overflow hit target (UI_00 §7.1).
class FolioSearchBar extends StatelessWidget {
  const FolioSearchBar({
    super.key,
    required this.controller,
    this.onChanged,
    this.onMorePressed,
    this.hintText = 'Search your library',
    this.semanticLabel = 'Search your library',
  });

  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onMorePressed;
  final String hintText;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      label: semanticLabel,
      child: Container(
        height: ControlSize.minTouchTarget,
        padding: const EdgeInsets.symmetric(horizontal: Space.lg),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(Radii.full),
        ),
        child: Row(
          children: [
            Icon(
              Icons.search,
              size: ControlSize.iconSm,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                maxLines: 1,
                style: AppText.bodyMd.copyWith(color: colors.onSurface),
                decoration: InputDecoration(
                  hintText: hintText,
                  hintStyle: AppText.bodyMd.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (onMorePressed != null)
              SizedBox(
                width: ControlSize.minTouchTarget,
                height: ControlSize.minTouchTarget,
                child: IconButton(
                  tooltip: 'More library options',
                  onPressed: onMorePressed,
                  icon: Icon(
                    Icons.more_vert,
                    size: ControlSize.iconSm,
                    color: colors.onSurfaceVariant,
                  ),
                  splashRadius: ControlSize.minTouchTarget / 2,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
