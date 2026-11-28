import 'package:material_ui/material_ui.dart';

import '../app_colors.dart';
import '../app_text.dart';
import '../app_tokens.dart';

/// Folio alert dialog shell (UI_00 §7). Screens supply title/content/actions;
/// this widget owns all visual styling.
class FolioDialog extends StatelessWidget {
  const FolioDialog({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
    this.semanticLabel,
  });

  final Widget title;
  final Widget content;
  final List<Widget> actions;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hairline = colors.outlineVariant.withValues(alpha: 0.4);

    return Semantics(
      container: true,
      label: semanticLabel,
      child: Dialog(
        backgroundColor: colors.surfaceContainerHigh,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        shadowColor: AppColors.transparent,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: Space.lg,
          vertical: Space.xl,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.xl),
          side: BorderSide(color: hairline),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.xl),
            boxShadow: AppShadows.xl,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 384),
            child: Padding(
              padding: const EdgeInsets.all(Space.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DefaultTextStyle(
                    style: AppText.titleMd.copyWith(color: colors.onSurface),
                    child: title,
                  ),
                  const SizedBox(height: Space.md),
                  DefaultTextStyle(
                    style: AppText.bodyMd.copyWith(color: colors.onSurface),
                    child: content,
                  ),
                  const SizedBox(height: Space.xl),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      for (final action in actions) ...[
                        if (action != actions.first)
                          const SizedBox(width: Space.sm),
                        action,
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows a [FolioDialog] with the theme's scrim from [buildFolioTheme].
Future<T?> showFolioDialog<T>({
  required BuildContext context,
  required Widget title,
  required Widget content,
  required List<Widget> actions,
  String? semanticLabel,
  bool barrierDismissible = true,
}) {
  final colors = Theme.of(context).colorScheme;
  final scrimAlpha = colors.brightness == Brightness.dark ? 0.75 : 0.6;

  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: colors.surfaceContainerLowest.withValues(alpha: scrimAlpha),
    builder: (context) => FolioDialog(
      title: title,
      content: content,
      actions: actions,
      semanticLabel: semanticLabel,
    ),
  );
}
