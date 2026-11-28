import 'package:material_ui/material_ui.dart';

import '../../../../core/design_system/design_system.dart';
import 'reader_action.dart';

/// Floating pill header with slot-budgeted actions and an always-visible
/// hamburger menu button (UI_03 §3.2–3.3).
class ReaderHeader extends StatelessWidget {
  const ReaderHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.actions,
    required this.onBack,
    required this.onOpenMenu,
  });

  final String title;
  final String subtitle;
  final List<ReaderAction> actions;
  final VoidCallback onBack;
  final VoidCallback onOpenMenu;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final pillWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width - 32;
        final layout = computeReaderHeaderLayout(
          actions: actions,
          pillWidth: pillWidth,
        );

        return Container(
          padding: const EdgeInsets.all(Space.sm),
          decoration: BoxDecoration(
            color: colors.surfaceContainerHigh.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(Radii.full),
            border: Border.all(
              color: colors.outlineVariant.withValues(alpha: 0.4),
            ),
            boxShadow: AppShadows.lg,
          ),
          child: Row(
            children: [
              _HeaderCircleButton(
                icon: Icons.arrow_back,
                tooltip: 'Back to library',
                onPressed: onBack,
              ),
              const SizedBox(width: Space.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.titleMd.copyWith(color: colors.onSurface),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bodySm.copyWith(
                        color: colors.onSurfaceVariant,
                        fontFeatures: AppText.tabular,
                      ),
                    ),
                  ],
                ),
              ),
              for (final action in layout.headerActions)
                _HeaderCircleButton(
                  icon: action.icon,
                  tooltip: action.label,
                  isActive: action.isActive,
                  onPressed: action.isEnabled ? action.onSelected : null,
                ),
              _HeaderCircleButton(
                icon: Icons.menu,
                tooltip: 'Reader menu',
                onPressed: onOpenMenu,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HeaderCircleButton extends StatelessWidget {
  const _HeaderCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.isActive = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final enabled = onPressed != null;

    return Semantics(
      button: true,
      enabled: enabled,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: SizedBox(
          width: ControlSize.minTouchTarget,
          height: ControlSize.minTouchTarget,
          child: Center(
            child: Material(
              color: isActive
                  ? colors.primary.withValues(alpha: 0.14)
                  : colors.surfaceContainerHighest,
              shape: CircleBorder(
                side: BorderSide(
                  color: isActive
                      ? colors.primary
                      : colors.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onPressed,
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(
                    icon,
                    size: 20,
                    color: !enabled
                        ? colors.onSurface.withValues(alpha: 0.38)
                        : (isActive ? colors.primary : colors.onSurface),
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
