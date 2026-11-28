import 'package:material_ui/material_ui.dart';

import '../app_text.dart';
import '../app_tokens.dart';

/// Label/value tile used by the Book Detail attribute grid (UI_00 §7).
class FolioStatTile extends StatelessWidget {
  const FolioStatTile({
    super.key,
    required this.label,
    required this.value,
    this.icon,
  });

  final String label;
  final String value;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: ControlSize.iconSm,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: Space.xs),
              ],
              Text(
                label,
                style: AppText.bodySm.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: Space.xs),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.titleMd.copyWith(color: colors.onSurface),
          ),
        ],
      ),
    );
  }
}
