import 'package:material_ui/material_ui.dart';

import '../../domain/cover/cover_thumbnail_service.dart';

/// Honest placeholder shown while a cover loads or when it cannot be made.
class CoverPlaceholder extends StatelessWidget {
  const CoverPlaceholder.loading({super.key}) : reason = null, label = null;

  const CoverPlaceholder.failure({super.key, required this.reason, this.label});

  final CoverFailureReason? reason;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final failureReason = reason;
    if (failureReason == null) {
      return const _LoadingCover();
    }

    final theme = Theme.of(context);
    final icon = switch (failureReason) {
      CoverFailureReason.locked => Icons.lock_outlined,
      CoverFailureReason.corrupt => Icons.broken_image_outlined,
      CoverFailureReason.noPages => Icons.description_outlined,
      CoverFailureReason.missingFile => Icons.folder_off_outlined,
      CoverFailureReason.timeout => Icons.hourglass_disabled_outlined,
      CoverFailureReason.cancelled ||
      CoverFailureReason.unknown => Icons.picture_as_pdf_outlined,
    };
    final label = this.label ?? failureReason.message;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 34, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingCover extends StatefulWidget {
  const _LoadingCover();

  @override
  State<_LoadingCover> createState() => _LoadingCoverState();
}

class _LoadingCoverState extends State<_LoadingCover>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    _reduceMotion = reduced;
    if (_reduceMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    if (_reduceMotion) {
      return ColoredBox(color: color);
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ColoredBox(
          color: Color.lerp(
            color,
            Theme.of(context).colorScheme.surfaceContainerHigh,
            _controller.value * 0.6,
          )!,
        );
      },
    );
  }
}
