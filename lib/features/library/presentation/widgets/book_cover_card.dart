import 'package:material_ui/material_ui.dart';

import '../../../../core/design_system/app_colors.dart';
import '../../domain/cover/cover_thumbnail_service.dart';
import '../../domain/models/book_list_item.dart';
import 'cover_image.dart';

/// One 3:4 cover card with title, quick menu and reading-progress badge.
class BookCoverCard extends StatelessWidget {
  const BookCoverCard({
    super.key,
    required this.item,
    required this.coverService,
    required this.requestWidthPx,
    required this.onOpen,
    required this.onMenu,
  });

  final BookListItem item;
  final CoverThumbnailService coverService;
  final int requestWidthPx;
  final VoidCallback onOpen;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final subtitle = item.lastOpenedLabel;

    return Semantics(
      button: true,
      label:
          '${item.title}. ${item.semanticsProgress}'
          '${subtitle == null ? '' : '. $subtitle'}',
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 3 / 4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.outlineVariant),
                  color: colors.surfaceContainerHighest,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CoverImage(
                        key: ValueKey(
                          '${item.id}_${item.contentHash}_$requestWidthPx',
                        ),
                        item: item,
                        service: coverService,
                        requestWidthPx: requestWidthPx,
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Semantics(
                          button: true,
                          label: 'More options for ${item.title}',
                          child: Tooltip(
                            message: 'More options for ${item.title}',
                            child: InkResponse(
                              onTap: onMenu,
                              radius: 20,
                              child: SizedBox(
                                width: 48,
                                height: 48,
                                child: Align(
                                  alignment: Alignment.topRight,
                                  child: Padding(
                                    padding: const EdgeInsets.only(
                                      top: 6,
                                      right: 6,
                                    ),
                                    child: Container(
                                      width: 22,
                                      height: 22,
                                      decoration: const BoxDecoration(
                                        color: AppColors.coverMenuScrim,
                                        shape: BoxShape.circle,
                                      ),
                                      alignment: Alignment.center,
                                      child: const Icon(
                                        Icons.more_vert,
                                        size: 15,
                                        color: AppColors.coverBadgeForeground,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (item.progressPercent != null)
                        Positioned(
                          right: 6,
                          bottom: 6,
                          child: _ProgressBadge(percent: item.progressPercent!),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.start,
              style: text.bodyMedium?.copyWith(color: colors.onSurface),
            ),
            if (subtitle != null)
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProgressBadge extends StatelessWidget {
  const _ProgressBadge({required this.percent});

  final double percent;

  @override
  Widget build(BuildContext context) {
    final clamped = percent.clamp(0.0, 100.0);
    final value = clamped / 100.0;

    return Semantics(
      label: '${clamped.round()} percent read',
      child: SizedBox(
        width: 30,
        height: 30,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.coverBadgeBackground,
            shape: BoxShape.circle,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: Padding(
                  padding: const EdgeInsets.all(2.5),
                  child: CircularProgressIndicator(
                    value: value,
                    strokeWidth: 2.5,
                    color: AppColors.coverProgressFill,
                    backgroundColor: AppColors.coverProgressTrack,
                  ),
                ),
              ),
              Text(
                '${clamped.round()}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.coverBadgeForeground,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
