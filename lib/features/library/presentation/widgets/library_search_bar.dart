import 'package:material_ui/material_ui.dart';

import '../cubit/library_state.dart';

const String _importAction = 'import';

/// Floating search field with the library overflow menu.
class LibrarySearchBar extends StatefulWidget {
  const LibrarySearchBar({
    super.key,
    required this.query,
    required this.onQueryChanged,
    required this.onSortSelected,
    required this.onImport,
  });

  final String query;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<LibrarySort> onSortSelected;
  final VoidCallback onImport;

  @override
  State<LibrarySearchBar> createState() => _LibrarySearchBarState();
}

class _LibrarySearchBarState extends State<LibrarySearchBar> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.query);
  }

  @override
  void didUpdateWidget(LibrarySearchBar old) {
    super.didUpdateWidget(old);
    if (widget.query != _controller.text) {
      _controller.text = widget.query;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
      child: Material(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(28),
        child: Row(
          children: [
            const SizedBox(width: 16),
            Icon(Icons.search, color: colors.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _controller,
                onChanged: widget.onQueryChanged,
                maxLines: 1,
                decoration: InputDecoration(
                  hintText: 'Search your library',
                  border: InputBorder.none,
                  isDense: true,
                  hintStyle: TextStyle(color: colors.onSurfaceVariant),
                ),
              ),
            ),
            PopupMenuButton<Object>(
              tooltip: 'Library options',
              icon: Icon(Icons.more_vert, color: colors.onSurfaceVariant),
              onSelected: (value) {
                if (value == _importAction) {
                  widget.onImport();
                } else if (value is LibrarySort) {
                  widget.onSortSelected(value);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem<Object>(
                  value: LibrarySort.title,
                  child: Text('Sort by title'),
                ),
                PopupMenuItem<Object>(
                  value: LibrarySort.dateAdded,
                  child: Text('Sort by date added'),
                ),
                PopupMenuItem<Object>(
                  value: LibrarySort.lastOpened,
                  child: Text('Sort by last opened'),
                ),
                PopupMenuDivider(),
                PopupMenuItem<Object>(
                  value: _importAction,
                  child: Text('Import PDF'),
                ),
              ],
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}
