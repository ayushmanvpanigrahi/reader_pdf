import 'package:material_ui/material_ui.dart';

import '../app_tokens.dart';

/// Standard 40x4 dp drag handle for modal bottom sheets (UI_03 §6.1).
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).colorScheme.outlineVariant;
    return Padding(
      padding: const EdgeInsets.only(top: Space.md, bottom: Space.xs),
      child: Center(
        child: ExcludeSemantics(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: outline,
              borderRadius: BorderRadius.circular(Radii.full),
            ),
          ),
        ),
      ),
    );
  }
}
