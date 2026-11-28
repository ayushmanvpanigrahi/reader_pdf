import 'package:material_ui/material_ui.dart';

import '../../../../core/design_system/design_system.dart';

/// Floating bottom page scrubber that previews page numbers while dragging
/// and commits navigation only on [onChangeEnd] (UI_03 §3.4).
class PdfPageSlider extends StatefulWidget {
  const PdfPageSlider({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.onPageSelected,
  });

  final int currentPage;
  final int totalPages;
  final ValueChanged<int> onPageSelected;

  @override
  State<PdfPageSlider> createState() => _PdfPageSliderState();
}

class _PdfPageSliderState extends State<PdfPageSlider> {
  double? _dragValue;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final total = widget.totalPages > 0 ? widget.totalPages : 1;
    final maxP = total > 1 ? total.toDouble() : 1.0;
    final value = (_dragValue ?? widget.currentPage.toDouble()).clamp(
      1.0,
      maxP,
    );
    final displayPage = value.round();
    final percent = ((displayPage / total) * 100).round().clamp(0, 100);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.lg,
        vertical: Space.md,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(Radii.xl),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.4)),
        boxShadow: AppShadows.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Page $displayPage of $total',
                style: AppText.titleMd.copyWith(
                  color: colors.onSurface,
                  fontFeatures: AppText.tabular,
                ),
              ),
              Text(
                '$percent% completed',
                style: AppText.bodySm.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w600,
                  fontFeatures: AppText.tabular,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: colors.primary,
              inactiveTrackColor: colors.surfaceContainerHighest,
              thumbColor: colors.primary,
              overlayColor: colors.primary.withValues(alpha: 0.12),
            ),
            child: Slider(
              value: value,
              min: 1.0,
              max: maxP,
              divisions: total > 1 ? total - 1 : null,
              label: 'Page $displayPage',
              onChanged: total > 1
                  ? (val) => setState(() => _dragValue = val)
                  : null,
              onChangeEnd: total > 1
                  ? (val) {
                      setState(() => _dragValue = null);
                      widget.onPageSelected(val.round());
                    }
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
