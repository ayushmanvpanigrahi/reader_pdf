import 'package:material_ui/material_ui.dart';

import '../app_text.dart';
import '../app_tokens.dart';

/// Small pill action used for sort and "Select all" (UI_00 §7.7).
class FolioPillButton extends StatelessWidget {
  const FolioPillButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.semanticLabel,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: semanticLabel ?? label,
      child: SizedBox(
        height: ControlSize.minTouchTarget,
        child: Material(
          color: colors.surfaceContainerHigh,
          surfaceTintColor: colors.surfaceTint,
          borderRadius: BorderRadius.circular(Radii.full),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.md,
                vertical: Space.xs,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: ControlSize.iconSm, color: colors.onSurface),
                  const SizedBox(width: Space.xs),
                  Text(
                    label,
                    style: AppText.bodySm.copyWith(color: colors.onSurface),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
