import 'package:material_ui/material_ui.dart';

import '../app_tokens.dart';

/// Subtle circular icon button with a 48 dp hit target (UI_00 §7.6).
class FolioIconButton extends StatelessWidget {
  const FolioIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.color,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: semanticLabel,
      child: SizedBox(
        width: ControlSize.minTouchTarget,
        height: ControlSize.minTouchTarget,
        child: Center(
          child: Material(
            color: colors.surfaceContainerHigh,
            surfaceTintColor: colors.surfaceTint,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: SizedBox(
                width: ControlSize.iconButtonVisual,
                height: ControlSize.iconButtonVisual,
                child: Icon(
                  icon,
                  size: ControlSize.iconSm,
                  color: color ?? colors.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
