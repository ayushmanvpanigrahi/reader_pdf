import 'package:material_ui/material_ui.dart';

import '../../../../core/design_system/design_system.dart';

/// Top gradient scrim behind the status bar while reader chrome is visible
/// so status-bar icons remain legible over page content (UI_03 §3.4).
class ReaderTopScrim extends StatelessWidget {
  const ReaderTopScrim({super.key});

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    final topPadding = MediaQuery.paddingOf(context).top;

    return IgnorePointer(
      child: Container(
        height: topPadding + Space.md,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [surface.withValues(alpha: 0.70), AppColors.transparent],
          ),
        ),
      ),
    );
  }
}
