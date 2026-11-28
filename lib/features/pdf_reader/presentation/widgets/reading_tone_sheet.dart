import 'package:material_ui/material_ui.dart';

import '../../../../core/design_system/design_system.dart';
import '../cubit/pdf_reader_state.dart';

Future<void> showReadingToneSheet(
  BuildContext context, {
  required PdfReadingMode currentMode,
  required ValueChanged<PdfReadingMode> onSelectMode,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: Theme.of(context).colorScheme.surface,
    constraints: const BoxConstraints(maxWidth: 640),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
    ),
    builder: (sheetContext) => ReadingToneSheet(
      currentMode: currentMode,
      onSelectMode: (mode) {
        onSelectMode(mode);
        Navigator.of(sheetContext).pop();
      },
    ),
  );
}

/// Scrollable, safe-area padded 2-column Reading Tone picker that scales with
/// system text size without clipping bottom cards (UI_03 §8).
class ReadingToneSheet extends StatelessWidget {
  const ReadingToneSheet({
    super.key,
    required this.currentMode,
    required this.onSelectMode,
  });

  final PdfReadingMode currentMode;
  final ValueChanged<PdfReadingMode> onSelectMode;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final colors = Theme.of(context).colorScheme;
    final maxHeight = media.size.height * 0.85;

    const options = <_ToneOption>[
      _ToneOption(
        mode: PdfReadingMode.standard,
        label: 'Original',
        subtitle: 'Standard daytime white',
        bgColor: AppColors.toneOriginalBg,
        fgColor: AppColors.toneOriginalFg,
      ),
      _ToneOption(
        mode: PdfReadingMode.sepia,
        label: 'Warm Sepia',
        subtitle: 'Soft amber eye comfort',
        bgColor: AppColors.toneSepiaBg,
        fgColor: AppColors.toneSepiaFg,
      ),
      _ToneOption(
        mode: PdfReadingMode.nightComfort,
        label: 'Night Comfort',
        subtitle: 'Illustrated & photo books',
        badge: 'Natural Photos',
        bgColor: AppColors.toneNightBg,
        fgColor: AppColors.toneNightFg,
      ),
      _ToneOption(
        mode: PdfReadingMode.oledDark,
        label: 'E-Ink OLED',
        subtitle: 'Text-only novels',
        badge: 'True Black',
        bgColor: AppColors.toneOledBg,
        fgColor: AppColors.toneOledFg,
      ),
    ];

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          Space.lg,
          0,
          Space.lg,
          Space.lg + media.padding.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetHandle(),
            const SizedBox(height: Space.sm),
            Text(
              'Reading Tone',
              style: AppText.headlineMd.copyWith(color: colors.onSurface),
            ),
            const SizedBox(height: Space.lg),
            LayoutBuilder(
              builder: (context, constraints) {
                final cardWidth = (constraints.maxWidth - Space.md) / 2;
                return Wrap(
                  spacing: Space.md,
                  runSpacing: Space.md,
                  children: [
                    for (final option in options)
                      SizedBox(
                        width: cardWidth,
                        child: _ToneCard(
                          option: option,
                          isSelected: currentMode == option.mode,
                          onTap: () => onSelectMode(option.mode),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ToneOption {
  const _ToneOption({
    required this.mode,
    required this.label,
    required this.subtitle,
    required this.bgColor,
    required this.fgColor,
    this.badge,
  });

  final PdfReadingMode mode;
  final String label;
  final String subtitle;
  final String? badge;
  final Color bgColor;
  final Color fgColor;
}

class _ToneCard extends StatelessWidget {
  const _ToneCard({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  final _ToneOption option;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${option.label}, ${option.subtitle}',
      child: Material(
        color: option.bgColor,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 112),
            padding: const EdgeInsets.all(Space.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected
                    ? colors.primary
                    : colors.outlineVariant.withValues(alpha: 0.4),
                width: isSelected ? 2 : 1,
              ),
              boxShadow: AppShadows.lg,
            ),
            child: Stack(
              children: [
                if (isSelected)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Icon(
                      Icons.check_circle,
                      size: 18,
                      color: colors.primary,
                    ),
                  ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        option.label,
                        textAlign: TextAlign.center,
                        style: AppText.titleMd.copyWith(color: option.fgColor),
                      ),
                      const SizedBox(height: Space.xs),
                      Text(
                        option.subtitle,
                        textAlign: TextAlign.center,
                        style: AppText.bodySm.copyWith(
                          color: option.fgColor.withValues(alpha: 0.78),
                        ),
                      ),
                      if (option.badge != null) ...[
                        const SizedBox(height: Space.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.sm,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: option.fgColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(Radii.sm),
                          ),
                          child: Text(
                            option.badge!,
                            textAlign: TextAlign.center,
                            style: AppText.labelSm.copyWith(
                              color: option.fgColor,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
