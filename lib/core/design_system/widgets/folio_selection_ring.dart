import 'package:material_ui/material_ui.dart';

import '../app_tokens.dart';

/// Draws a 2 dp primary ring OUTSIDE the child's 12 dp cover radius so the
/// image is never shrunk (UI_00 §7.3).
class FolioSelectionRing extends StatelessWidget {
  const FolioSelectionRing({
    super.key,
    required this.selected,
    required this.child,
  });

  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : AppMotion.stateChange,
      curve: AppMotion.stateChangeCurve,
      padding: EdgeInsets.all(selected ? 2 : 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.md + 2),
        border: selected ? Border.all(color: colors.primary, width: 2) : null,
      ),
      child: child,
    );
  }
}
