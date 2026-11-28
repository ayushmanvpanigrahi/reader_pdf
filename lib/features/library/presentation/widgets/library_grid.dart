import 'package:material_ui/material_ui.dart';

import '../../domain/cover/cover_cache_key.dart';
import '../../domain/cover/cover_thumbnail_service.dart';
import '../../domain/models/book_list_item.dart';
import 'book_cover_card.dart';

/// Responsive sliver grid; column count and cell height follow the viewport
/// and text scale instead of a hard-coded aspect ratio.
class LibraryGrid extends StatelessWidget {
  const LibraryGrid({
    super.key,
    required this.items,
    required this.coverService,
    required this.onOpen,
    required this.onMenu,
  });

  final List<BookListItem> items;
  final CoverThumbnailService coverService;
  final ValueChanged<BookListItem> onOpen;
  final ValueChanged<BookListItem> onMenu;

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        const horizontalPadding = 16.0;
        const gap = 12.0;
        const maxCellWidth = 140.0;

        final usable = (constraints.crossAxisExtent - horizontalPadding * 2)
            .clamp(120.0, 2400.0)
            .toDouble();
        final columns = (usable / (maxCellWidth + gap)).ceil().clamp(2, 8);
        final cellWidth = (usable - gap * (columns - 1)) / columns;
        final coverHeight = cellWidth * 4 / 3;

        final scaler = MediaQuery.textScalerOf(context);
        final titleBlock = scaler.scale(14) * 1.3 * 2 + 4;
        final subtitleBlock = scaler.scale(11) * 1.3 + 2;
        final mainAxisExtent = coverHeight + 8 + titleBlock + subtitleBlock;
        final requestWidth = coverWidthBucket(
          (cellWidth * MediaQuery.devicePixelRatioOf(context)).ceil(),
        );

        return SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            horizontalPadding,
            8,
            horizontalPadding,
            96,
          ),
          sliver: SliverGrid(
            delegate: SliverChildBuilderDelegate((context, index) {
              final item = items[index];
              return BookCoverCard(
                key: ValueKey(item.id),
                item: item,
                coverService: coverService,
                requestWidthPx: requestWidth,
                onOpen: () => onOpen(item),
                onMenu: () => onMenu(item),
              );
            }, childCount: items.length),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: gap,
              mainAxisSpacing: 16,
              mainAxisExtent: mainAxisExtent,
            ),
          ),
        );
      },
    );
  }
}
