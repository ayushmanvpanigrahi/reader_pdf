import 'dart:ui' show SemanticsRole;

import 'package:material_ui/material_ui.dart';

import '../app_tokens.dart';

/// Folio progress bar: rounded track + primary fill (UI_00 §7).
class FolioProgressBar extends StatelessWidget {
  const FolioProgressBar({
    super.key,
    required this.fraction,
    this.height = 2,
    this.semanticLabel,
  });

  final double fraction;
  final double height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final value = fraction.clamp(0.0, 1.0);

    return Semantics(
      role: SemanticsRole.progressBar,
      label: semanticLabel,
      value: '${(value * 100).round()}%',
      child: SizedBox(
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Radii.full),
          child: DecoratedBox(
            decoration: BoxDecoration(color: colors.surfaceContainerHighest),
            child: Align(
              alignment: Alignment.centerLeft,
              widthFactor: value == 0 ? 0.0001 : value,
              child: DecoratedBox(
                decoration: BoxDecoration(color: colors.primary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
