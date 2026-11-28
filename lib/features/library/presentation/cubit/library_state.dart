import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/models/book_list_item.dart';

enum LibraryTab { recent, library, folders }

enum LibrarySort { title, dateAdded, lastOpened }

enum LibraryStatus { initial, loading, ready, empty, failure }

/// Immutable library view state with an explicit status.
final class LibraryState extends Equatable {
  const LibraryState({
    this.status = LibraryStatus.initial,
    this.items = const <BookListItem>[],
    this.query = '',
    this.tab = LibraryTab.library,
    this.sort = LibrarySort.title,
    this.failure,
    this.folderPlaceholder = false,
    this.totalCount = 0,
  });

  final LibraryStatus status;
  final List<BookListItem> items;
  final String query;
  final LibraryTab tab;
  final LibrarySort sort;
  final Failure? failure;
  final bool folderPlaceholder;
  final int totalCount;

  LibraryState copyWith({
    LibraryStatus? status,
    List<BookListItem>? items,
    String? query,
    LibraryTab? tab,
    LibrarySort? sort,
    Failure? failure,
    bool clearFailure = false,
    bool? folderPlaceholder,
    int? totalCount,
  }) {
    return LibraryState(
      status: status ?? this.status,
      items: items ?? this.items,
      query: query ?? this.query,
      tab: tab ?? this.tab,
      sort: sort ?? this.sort,
      failure: clearFailure ? null : failure ?? this.failure,
      folderPlaceholder: folderPlaceholder ?? this.folderPlaceholder,
      totalCount: totalCount ?? this.totalCount,
    );
  }

  @override
  List<Object?> get props => [
    status,
    items,
    query,
    tab,
    sort,
    failure,
    folderPlaceholder,
    totalCount,
  ];
}

/// Pure local filter/sort used by the cubit and unit tests.
List<BookListItem> filterLibraryItems({
  required List<BookListItem> source,
  required String query,
  required LibraryTab tab,
  required LibrarySort sort,
}) {
  if (tab == LibraryTab.folders) return const <BookListItem>[];

  final needle = query.trim().toLowerCase();
  final items = needle.isEmpty
      ? List<BookListItem>.of(source)
      : source
            .where((item) => item.title.toLowerCase().contains(needle))
            .toList();

  if (tab == LibraryTab.recent) {
    final recent = items.where((item) => item.lastOpenedAt != null).toList()
      ..sort((a, b) => b.lastOpenedAt!.compareTo(a.lastOpenedAt!));
    return recent;
  }

  switch (sort) {
    case LibrarySort.title:
      items.sort(
        (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      );
    case LibrarySort.dateAdded:
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    case LibrarySort.lastOpened:
      items.sort(
        (a, b) => (b.lastOpenedAt?.microsecondsSinceEpoch ?? 0).compareTo(
          a.lastOpenedAt?.microsecondsSinceEpoch ?? 0,
        ),
      );
  }
  return items;
}
