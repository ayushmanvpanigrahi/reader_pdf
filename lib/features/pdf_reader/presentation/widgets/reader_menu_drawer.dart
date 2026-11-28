import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/design_system/design_system.dart';
import 'reader_action.dart';

/// End drawer listing all registered reader actions grouped by category
/// (UI_03 §4).
class ReaderMenuDrawer extends StatelessWidget {
  const ReaderMenuDrawer({
    super.key,
    required this.bookTitle,
    required this.totalPages,
    required this.actions,
  });

  final String bookTitle;
  final int totalPages;
  final List<ReaderAction> actions;

  String _groupTitle(ReaderMenuGroup group) => switch (group) {
    ReaderMenuGroup.reading => 'Reading',
    ReaderMenuGroup.text => 'Text & AI',
    ReaderMenuGroup.book => 'Book',
  };

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final drawerWidth = math.min(
      320.0,
      MediaQuery.sizeOf(context).width * 0.85,
    );

    return Drawer(
      width: drawerWidth,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(left: Radius.circular(Radii.xl)),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: Space.lg),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.lg,
                Space.sm,
                Space.lg,
                Space.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bookTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.titleMd.copyWith(color: colors.onSurface),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    '$totalPages ${totalPages == 1 ? 'page' : 'pages'}',
                    style: AppText.bodySm.copyWith(
                      color: colors.onSurfaceVariant,
                      fontFeatures: AppText.tabular,
                    ),
                  ),
                ],
              ),
            ),
            Divider(
              height: 1,
              color: colors.outlineVariant.withValues(alpha: 0.4),
            ),
            for (final group in ReaderMenuGroup.values)
              ..._buildGroup(context, group),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildGroup(BuildContext context, ReaderMenuGroup group) {
    final groupActions = actions
        .where((action) => action.group == group)
        .toList(growable: false);
    if (groupActions.isEmpty) return const <Widget>[];

    final colors = Theme.of(context).colorScheme;
    return <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(
          Space.lg,
          Space.lg,
          Space.lg,
          Space.xs,
        ),
        child: Text(
          _groupTitle(group),
          style: AppText.labelSm.copyWith(color: colors.onSurfaceVariant),
        ),
      ),
      for (final action in groupActions)
        ListTile(
          minTileHeight: 56,
          enabled: action.isEnabled,
          leading: Icon(
            action.icon,
            size: 24,
            color: !action.isEnabled
                ? colors.onSurface.withValues(alpha: 0.38)
                : (action.isActive ? colors.primary : colors.onSurface),
          ),
          title: Text(
            action.label,
            style: AppText.bodyMd.copyWith(
              color: !action.isEnabled
                  ? colors.onSurface.withValues(alpha: 0.38)
                  : (action.isActive ? colors.primary : colors.onSurface),
            ),
          ),
          trailing: action.trailingText != null
              ? Text(
                  action.trailingText!,
                  style: AppText.bodySm.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                )
              : null,
          onTap: action.isEnabled
              ? () {
                  Navigator.of(context).pop();
                  action.onSelected();
                }
              : null,
        ),
    ];
  }
}
