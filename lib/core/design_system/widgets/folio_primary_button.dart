import 'package:material_ui/material_ui.dart';

import '../app_colors.dart';
import '../app_text.dart';
import '../app_tokens.dart';

/// Full-width primary action (UI_00 §7.4).
class FolioPrimaryButton extends StatelessWidget {
  const FolioPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      label: semanticLabel ?? label,
      button: true,
      child: SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: onPressed,
          style: ButtonStyle(
            backgroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
              if (states.contains(WidgetState.disabled)) {
                return colors.primaryContainer.withValues(alpha: 0.12);
              }
              if (states.contains(WidgetState.pressed) ||
                  states.contains(WidgetState.hovered)) {
                return colors.primaryContainer.withValues(alpha: 0.9);
              }
              return colors.primaryContainer;
            }),
            foregroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
              if (states.contains(WidgetState.disabled)) {
                return colors.onPrimaryContainer.withValues(alpha: 0.38);
              }
              return colors.onPrimaryContainer;
            }),
            surfaceTintColor: WidgetStateProperty.all<Color?>(
              AppColors.transparent,
            ),
            shape: WidgetStateProperty.all<OutlinedBorder>(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.lg),
              ),
            ),
            padding: WidgetStateProperty.all<EdgeInsetsGeometry>(
              const EdgeInsets.symmetric(
                horizontal: Space.lg,
                vertical: Space.md,
              ),
            ),
            textStyle: WidgetStateProperty.all<TextStyle?>(AppText.labelLg),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: ControlSize.iconSm),
                const SizedBox(width: Space.sm),
              ],
              Text(label),
            ],
          ),
        ),
      ),
    );
  }
}
