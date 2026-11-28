import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injection.dart';
import '../domain/cover/cover_thumbnail_service.dart';
import '../domain/models/book_list_item.dart';
import 'cubit/library_cubit.dart';
import 'cubit/library_state.dart';
import 'widgets/empty_library.dart';
import 'widgets/library_grid.dart';
import 'widgets/library_search_bar.dart';

/// Library entry point. The cubit is screen-scoped and owned by BlocProvider.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<LibraryCubit>(
      create: (_) => getIt<LibraryCubit>()
        ..loadBooks()
        ..startWatching(),
      child: const _LibraryView(),
    );
  }
}

class _LibraryView extends StatefulWidget {
  const _LibraryView();

  @override
  State<_LibraryView> createState() => _LibraryViewState();
}

class _LibraryViewState extends State<_LibraryView>
    with SingleTickerProviderStateMixin {
  late final LibraryCubit _cubit;
  late final TabController _tabController;
  StreamSubscription<LibraryState>? _stateSubscription;

  CoverThumbnailService get _coverService => getIt<CoverThumbnailService>();

  @override
  void initState() {
    super.initState();
    _cubit = context.read<LibraryCubit>();
    _tabController = TabController(
      length: LibraryTab.values.length,
      vsync: this,
      initialIndex: _cubit.state.tab.index,
    );
    _tabController.addListener(_onTabChanged);
    _stateSubscription = _cubit.stream.listen((state) {
      if (!_tabController.indexIsChanging &&
          _tabController.index != state.tab.index) {
        _tabController.animateTo(state.tab.index);
      }
    });
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging || !mounted) return;
    _cubit.setTab(LibraryTab.values[_tabController.index]);
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _stateSubscription?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              snap: true,
              automaticallyImplyLeading: false,
              titleSpacing: 0,
              backgroundColor: colors.surface,
              title: LibrarySearchBar(
                query: _cubit.state.query,
                onQueryChanged: _cubit.setQuery,
                onSortSelected: _cubit.setSort,
                onImport: _handleImport,
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _TabHeaderDelegate(
                child: TabBar(
                  controller: _tabController,
                  labelColor: colors.primary,
                  unselectedLabelColor: colors.onSurfaceVariant,
                  indicatorColor: colors.primary,
                  tabs: const [
                    Tab(text: 'Recent'),
                    Tab(text: 'Library'),
                    Tab(text: 'Folders'),
                  ],
                ),
              ),
            ),
            BlocBuilder<LibraryCubit, LibraryState>(
              builder: (context, state) {
                if (state.status == LibraryStatus.failure &&
                    state.failure != null) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: LibraryErrorState(
                      message: state.failure!.message,
                      onRetry: _cubit.loadBooks,
                    ),
                  );
                }
                if (state.tab == LibraryTab.folders) {
                  return const SliverFillRemaining(
                    hasScrollBody: false,
                    child: FoldersComingSoon(),
                  );
                }
                if (state.status == LibraryStatus.loading ||
                    state.status == LibraryStatus.initial) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: CircularProgressIndicator(color: colors.primary),
                    ),
                  );
                }
                if (state.status == LibraryStatus.empty) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyLibrary(
                      onImport: _handleImport,
                      hasQuery: state.query.trim().isNotEmpty,
                    ),
                  );
                }
                return LibraryGrid(
                  items: state.items,
                  coverService: _coverService,
                  onOpen: (item) async {
                    await context.push('/reader/${item.id}');
                    if (mounted) await _cubit.loadBooks();
                  },
                  onMenu: (item) => _showCardMenu(context, item),
                );
              },
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _handleImport,
        tooltip: 'Import PDF',
        child: const Icon(Icons.folder_open_outlined),
      ),
    );
  }

  Future<void> _showCardMenu(BuildContext context, BookListItem item) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.open_in_new_outlined),
              title: const Text('Open'),
              onTap: () => Navigator.of(sheetContext).pop('open'),
            ),
            ListTile(
              leading: const Icon(Icons.info_outlined),
              title: const Text('Details'),
              onTap: () => Navigator.of(sheetContext).pop('details'),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Rename'),
              onTap: () => Navigator.of(sheetContext).pop('rename'),
            ),
            ListTile(
              leading: Icon(
                Icons.delete_outline,
                color: Theme.of(sheetContext).colorScheme.error,
              ),
              title: Text(
                'Delete',
                style: TextStyle(
                  color: Theme.of(sheetContext).colorScheme.error,
                ),
              ),
              onTap: () => Navigator.of(sheetContext).pop('delete'),
            ),
          ],
        ),
      ),
    );

    if (!context.mounted || action == null) return;
    switch (action) {
      case 'open':
        await context.push('/reader/${item.id}');
        if (context.mounted) await _cubit.loadBooks();
      case 'details':
        await _showDetails(context, item);
      case 'rename':
        await _showRenameDialog(context, item);
      case 'delete':
        await _confirmDelete(context, item);
    }
  }

  Future<void> _showDetails(BuildContext context, BookListItem item) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(item.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pages: ${item.pageCount}'),
            Text('Size: ${_formatSize(item.fileSize)}'),
            Text('Last opened: ${item.lastOpenedLabel ?? 'Never'}'),
            Text('Progress: ${item.semanticsProgress}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleImport() async {
    final pending = await _cubit.pickPdfForImport();
    if (pending == null || !mounted) return;

    if (pending.existingDuplicate == null) {
      await _cubit.completeImport(pending);
      return;
    }

    final action = await showDialog<_DuplicateImportAction>(
      context: context,
      builder: (dialogContext) {
        final colors = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          icon: Icon(
            Icons.warning_amber_rounded,
            color: colors.tertiary,
            size: 32,
          ),
          title: const Text('Duplicate PDF'),
          content: Text(
            'A PDF named "${pending.existingDuplicate!.title}" is already in your library. '
            'Would you like to cancel, rename it, or re-import to replace the existing copy?',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext)
                      .pop(_DuplicateImportAction.cancel),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext)
                      .pop(_DuplicateImportAction.rename),
              child: const Text('Rename'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext)
                      .pop(_DuplicateImportAction.reimport),
              child: const Text('Re-import'),
            ),
          ],
        );
      },
    );

    if (!mounted || action == null || action == _DuplicateImportAction.cancel) {
      return;
    }

    if (action == _DuplicateImportAction.reimport) {
      await _cubit.completeImport(pending, replaceExisting: true);
      return;
    }

    final newTitle = await showDialog<String>(
      context: context,
      builder: (_) => _RenameBookDialog(
        initialTitle: pending.suggestedTitle,
        dialogTitle: 'Rename PDF',
        confirmLabel: 'Import',
        isDuplicateTitle: (value) => _cubit.hasBookWithTitle(value),
      ),
    );
    if (!mounted || newTitle == null || newTitle.trim().isEmpty) return;
    await _cubit.completeImport(pending, customTitle: newTitle.trim());
  }

  Future<void> _showRenameDialog(
    BuildContext context,
    BookListItem item,
  ) async {
    final newTitle = await showDialog<String>(
      context: context,
      builder: (_) => _RenameBookDialog(
        initialTitle: item.title,
        isDuplicateTitle: (value) =>
            _cubit.hasBookWithTitle(value, excludeBookId: item.id),
      ),
    );
    if (newTitle != null && newTitle.trim().isNotEmpty && mounted) {
      await _cubit.renameBook(item.id, newTitle);
    }
  }

  Future<void> _confirmDelete(BuildContext context, BookListItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete book?'),
        content: Text(
          'Remove "${item.title}" and its cached cover from this device?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _cubit.deleteBook(item.id);
    }
  }

  static String _formatSize(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class _TabHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _TabHeaderDelegate({required this.child});

  final Widget child;

  @override
  double get minExtent => 48;

  @override
  double get maxExtent => 48;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _TabHeaderDelegate oldDelegate) =>
      oldDelegate.child != child;
}

enum _DuplicateImportAction { cancel, rename, reimport }

class _RenameBookDialog extends StatefulWidget {
  const _RenameBookDialog({
    required this.initialTitle,
    this.dialogTitle = 'Rename book',
    this.confirmLabel = 'Save',
    this.isDuplicateTitle,
  });

  final String initialTitle;
  final String dialogTitle;
  final String confirmLabel;
  final bool Function(String title)? isDuplicateTitle;

  @override
  State<_RenameBookDialog> createState() => _RenameBookDialogState();
}

class _RenameBookDialogState extends State<_RenameBookDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialTitle);
    _errorText = _validate(_controller.text);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _validate(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return 'Title cannot be empty';
    }
    if (widget.isDuplicateTitle?.call(trimmed) == true) {
      return 'A PDF with this name already exists';
    }
    return null;
  }

  void _submit() {
    final error = _validate(_controller.text);
    if (error != null) {
      setState(() => _errorText = error);
      return;
    }
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.dialogTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: 1,
        decoration: InputDecoration(
          labelText: 'Display title',
          errorText: _errorText,
        ),
        onChanged: (value) {
          final nextError = _validate(value);
          if (nextError != _errorText) {
            setState(() => _errorText = nextError);
          }
        },
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _errorText == null ? _submit : null,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
