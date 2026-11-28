import 'package:material_ui/material_ui.dart';

import '../app_text.dart';
import '../app_tokens.dart';

/// Pill badge identifying whether text came from ML Kit OCR or native PDF text.
class SourceChip extends StatelessWidget {
  const SourceChip({super.key, required this.isOcr});

  final bool isOcr;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = isOcr ? colors.tertiary : colors.secondary;
    final background = foreground.withValues(alpha: 0.16);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(Radii.sm),
      ),
      child: Text(
        isOcr ? 'ML Kit OCR' : 'PDF text',
        style: AppText.labelSm.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
