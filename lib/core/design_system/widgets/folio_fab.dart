import 'package:material_ui/material_ui.dart';

import '../app_colors.dart';
import '../app_tokens.dart';

/// 56 dp import FAB with Folio colors, shadow-lg and a 0.95 press scale
/// (UI_00 §7.5). The screen is responsible for placing it in the Scaffold.
class FolioFab extends StatefulWidget {
  const FolioFab({
    super.key,
    required this.icon,
    required this.onPressed,
    this.semanticLabel = 'Import PDF',
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String semanticLabel;

  @override
  State<FolioFab> createState() => _FolioFabState();
}

class _FolioFabState extends State<FolioFab> {
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: Focus(
        onFocusChange: (focused) {
          if (mounted) setState(() => _focused = focused);
        },
        child: AnimatedScale(
          scale: _pressed && !reduceMotion ? 0.95 : 1,
          duration: reduceMotion ? Duration.zero : AppMotion.stateChange,
          curve: AppMotion.stateChangeCurve,
          child: AnimatedContainer(
            duration: reduceMotion ? Duration.zero : AppMotion.stateChange,
            padding: EdgeInsets.all(_focused ? 2 : 0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Radii.lg + 2),
              border: _focused
                  ? Border.all(color: colors.primary, width: 2)
                  : null,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.lg),
                boxShadow: AppShadows.lg,
              ),
              child: Material(
                color: colors.primaryContainer,
                surfaceTintColor: AppColors.transparent,
                borderRadius: BorderRadius.circular(Radii.lg),
                elevation: 0,
                shadowColor: AppColors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(Radii.lg),
                  onTap: widget.onPressed,
                  onTapDown: (_) => setState(() => _pressed = true),
                  onTapUp: (_) => setState(() => _pressed = false),
                  onTapCancel: () => setState(() => _pressed = false),
                  child: SizedBox(
                    width: ControlSize.fab,
                    height: ControlSize.fab,
                    child: Icon(
                      widget.icon,
                      size: ControlSize.iconLg,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
