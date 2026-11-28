import 'package:material_ui/material_ui.dart';

/// Equal-width sticky tabs styled from the Folio theme (UI_00 §7.2).
class FolioTabBar extends StatelessWidget {
  const FolioTabBar({
    super.key,
    required this.controller,
    required this.tabs,
    this.onTap,
  });

  final TabController controller;
  final List<Widget> tabs;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          bottom: BorderSide(
            color: colors.outlineVariant.withValues(alpha: 0.4),
            width: 1,
          ),
        ),
      ),
      child: TabBar(
        controller: controller,
        onTap: onTap,
        isScrollable: false,
        tabs: tabs,
      ),
    );
  }
}
