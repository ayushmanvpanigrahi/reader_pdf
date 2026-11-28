import 'package:material_ui/material_ui.dart';

/// Friendly empty state; always offers a way to import the first PDF.
class EmptyLibrary extends StatelessWidget {
  const EmptyLibrary({
    super.key,
    required this.onImport,
    this.hasQuery = false,
  });

  final VoidCallback onImport;
  final bool hasQuery;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasQuery ? Icons.search_off_outlined : Icons.menu_book_outlined,
              size: 72,
              color: colors.primary.withAlpha(170),
            ),
            const SizedBox(height: 16),
            Text(
              hasQuery ? 'No matching books' : 'Your Library is Empty',
              textAlign: TextAlign.center,
              style: text.headlineSmall?.copyWith(color: colors.onSurface),
            ),
            const SizedBox(height: 8),
            Text(
              hasQuery
                  ? 'Try a different title or clear the search.'
                  : 'Import a PDF from your device to start reading.',
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
            if (!hasQuery) ...[
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onImport,
                icon: const Icon(Icons.file_open_outlined),
                label: const Text('Import PDF'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Honest failure state with a real retry action; never a blank screen.
class LibraryErrorState extends StatelessWidget {
  const LibraryErrorState({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 56, color: colors.error),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: colors.onSurface),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Placeholder shown for the out-of-scope Folders tab.
class FoldersComingSoon extends StatelessWidget {
  const FoldersComingSoon({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.folder_off_outlined,
            size: 64,
            color: colors.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'Folders are coming soon',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: colors.onSurface),
          ),
          const SizedBox(height: 8),
          Text(
            'For now, use search and sort to find your books.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
