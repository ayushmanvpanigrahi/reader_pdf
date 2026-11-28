import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p;

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/cover/cover_cache_key.dart';
import '../../domain/cover/cover_thumbnail_service.dart';
import '../../domain/models/book.dart';
import '../../domain/models/book_list_item.dart';
import '../../domain/models/reading_progress.dart';
import '../../domain/repositories/book_repository.dart';
import '../../domain/repositories/reading_progress_repository.dart';
import '../../domain/services/library_path_resolver.dart';
import 'library_state.dart';

typedef FilePickerFn = Future<List<PlatformFile>> Function();

/// Pending PDF import returned when the user picks a file, before confirmation.
class PendingPdfImport {
  const PendingPdfImport({
    required this.sourcePath,
    required this.fileName,
    required this.fileSize,
    required this.suggestedTitle,
    this.existingDuplicate,
  });

  final String sourcePath;
  final String fileName;
  final int fileSize;
  final String suggestedTitle;
  final Book? existingDuplicate;
}

/// Sorts/filters the library and coordinates import, rename, delete and covers.
class LibraryCubit extends Cubit<LibraryState> {
  LibraryCubit({
    required this.bookRepository,
    required this.progressRepository,
    this.coverService,
    PathResolver? pathResolver,
    this.contentHashBuilder,
    this.searchDebounce = const Duration(milliseconds: 250),
    this.filePicker,
  }) : pathResolver = pathResolver ?? FileLibraryPathResolver().resolve,
       super(const LibraryState());

  final IBookRepository bookRepository;
  final IReadingProgressRepository progressRepository;
  final CoverThumbnailService? coverService;
  final PathResolver pathResolver;
  final String Function(Book book, String absolutePath)? contentHashBuilder;
  final Duration searchDebounce;
  final FilePickerFn? filePicker;

  List<Book> _books = <Book>[];
  Map<String, ReadingProgress> _progress = <String, ReadingProgress>{};
  List<BookListItem> _allItems = <BookListItem>[];
  StreamSubscription<List<Book>>? _booksSubscription;
  Timer? _searchTimer;

  /// Subscribes to repository mutations so import/rename/delete update the grid.
  void startWatching() {
    _booksSubscription?.cancel();
    _booksSubscription = bookRepository.watchBooks().listen(
      (books) {
        _books = books;
        unawaited(_refreshProgressAndItems());
      },
      onError: (Object error, StackTrace stack) {
        if (isClosed) return;
        AppLogger.error(
          'Library stream error',
          error: error,
          stackTrace: stack,
        );
        emit(
          state.copyWith(
            status: LibraryStatus.failure,
            failure: UnexpectedFailure('Could not watch the library'),
          ),
        );
      },
    );
  }

  Future<void> loadBooks() async {
    if (isClosed) return;
    emit(state.copyWith(status: LibraryStatus.loading, clearFailure: true));
    try {
      final books = await bookRepository.getAllBooks();
      final progress = await progressRepository.getAllProgress();
      if (isClosed) return;
      _books = books;
      _progress = progress;
      await _rebuildItems();
    } catch (error, stack) {
      AppLogger.error(
        'Error loading library books',
        error: error,
        stackTrace: stack,
      );
      if (isClosed) return;
      emit(
        state.copyWith(
          status: LibraryStatus.failure,
          failure: UnexpectedFailure('Could not load books from library'),
        ),
      );
    }
  }

  void setQuery(String query) {
    _searchTimer?.cancel();
    _searchTimer = Timer(searchDebounce, () {
      if (isClosed) return;
      _emitView(query: query);
    });
  }

  void setTab(LibraryTab tab) => _emitView(tab: tab);

  void setSort(LibrarySort sort) => _emitView(sort: sort);

  /// Normalizes a book title for duplicate comparisons.
  static String normalizeTitle(String title) =>
      title.replaceAll(RegExp(r'[\s_]+'), ' ').trim().toLowerCase();

  /// Returns true if another book in the library already uses [title].
  bool hasBookWithTitle(String title, {String? excludeBookId}) {
    final needle = normalizeTitle(title);
    if (needle.isEmpty) return false;
    for (final book in _books) {
      if (excludeBookId != null && book.id == excludeBookId) continue;
      if (normalizeTitle(book.title) == needle) {
        return true;
      }
    }
    return false;
  }

  /// Picks a PDF and checks if a book with the same title already exists.
  Future<PendingPdfImport?> pickPdfForImport() async {
    try {
      final picker = filePicker;
      final files = picker != null
          ? await picker()
          : await FilePicker.pickFiles(
              type: FileType.custom,
              allowedExtensions: ['pdf'],
            );

      if (isClosed || files.isEmpty) return null;
      final file = files.first;
      final path = file.path;
      if (path == null) {
        if (!isClosed) {
          emit(
            state.copyWith(
              status: LibraryStatus.failure,
              failure: const UnexpectedFailure(
                'Cannot read file path on this platform.',
              ),
            ),
          );
        }
        return null;
      }

      final size = file.lengthSync() ?? await file.length() ?? 0;
      final rawTitle = p
          .basenameWithoutExtension(file.name)
          .replaceAll(RegExp(r'[\s_]+'), ' ')
          .trim();
      final suggestedTitle = rawTitle.isEmpty ? 'Untitled PDF' : rawTitle;

      final existingBooks = await bookRepository.getAllBooks();
      if (isClosed) return null;
      _books = existingBooks;

      Book? duplicate;
      final needle = normalizeTitle(suggestedTitle);
      for (final book in existingBooks) {
        if (normalizeTitle(book.title) == needle) {
          duplicate = book;
          break;
        }
      }

      return PendingPdfImport(
        sourcePath: path,
        fileName: file.name,
        fileSize: size,
        suggestedTitle: suggestedTitle,
        existingDuplicate: duplicate,
      );
    } catch (error, stack) {
      AppLogger.error(
        'Error picking PDF document',
        error: error,
        stackTrace: stack,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            status: LibraryStatus.failure,
            failure: UnexpectedFailure('Failed to pick PDF document'),
          ),
        );
      }
      return null;
    }
  }

  /// Completes importing a previously picked PDF, optionally replacing an
  /// existing duplicate or using a custom title.
  Future<void> completeImport(
    PendingPdfImport pending, {
    String? customTitle,
    bool replaceExisting = false,
  }) async {
    try {
      if (!isClosed) {
        emit(state.copyWith(status: LibraryStatus.loading, clearFailure: true));
      }
      if (replaceExisting && pending.existingDuplicate != null) {
        final existingId = pending.existingDuplicate!.id;
        await bookRepository.deleteBook(existingId);
        await coverService?.deleteCoversForBook(existingId);
      }
      final book = await bookRepository.importBook(
        sourcePath: pending.sourcePath,
        fileName: pending.fileName,
        fileSize: pending.fileSize,
        customTitle: customTitle,
      );
      if (isClosed) return;
      _enqueueImportCover(book);
      await loadBooks();
    } catch (error, stack) {
      AppLogger.error(
        'Error importing PDF document',
        error: error,
        stackTrace: stack,
      );
      if (isClosed) return;
      emit(
        state.copyWith(
          status: LibraryStatus.failure,
          failure: UnexpectedFailure('Failed to import PDF document'),
        ),
      );
    }
  }

  Future<void> importPdf() async {
    final pending = await pickPdfForImport();
    if (pending == null || isClosed) return;
    await completeImport(pending);
  }

  Future<void> renameBook(String id, String title) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    try {
      await bookRepository.updateBookTitle(id, trimmed);
      if (!isClosed) await loadBooks();
    } catch (error, stack) {
      AppLogger.error(
        'Error renaming book $id',
        error: error,
        stackTrace: stack,
      );
      if (isClosed) return;
      emit(
        state.copyWith(
          status: LibraryStatus.failure,
          failure: UnexpectedFailure('Failed to rename book'),
        ),
      );
    }
  }

  Future<void> deleteBook(String id) async {
    try {
      await bookRepository.deleteBook(id);
      await coverService?.deleteCoversForBook(id);
      if (!isClosed) await loadBooks();
    } catch (error, stack) {
      AppLogger.error(
        'Error deleting book $id',
        error: error,
        stackTrace: stack,
      );
      if (isClosed) return;
      emit(
        state.copyWith(
          status: LibraryStatus.failure,
          failure: UnexpectedFailure('Failed to delete book'),
        ),
      );
    }
  }

  Future<void> _refreshProgressAndItems() async {
    try {
      final progress = await progressRepository.getAllProgress();
      if (isClosed) return;
      _progress = progress;
      await _rebuildItems();
    } catch (error, stack) {
      AppLogger.error(
        'Error refreshing progress',
        error: error,
        stackTrace: stack,
      );
      if (isClosed) return;
      emit(
        state.copyWith(
          status: LibraryStatus.failure,
          failure: UnexpectedFailure('Could not refresh reading progress'),
        ),
      );
    }
  }

  Future<void> _rebuildItems() async {
    final items = await Future.wait<BookListItem>(
      _books.map((book) => _toItem(book)),
    );
    if (isClosed) return;
    _allItems = items;
    _emitView();
  }

  Future<BookListItem> _toItem(Book book) async {
    final absolute = await pathResolver(book.filePath);
    final hash =
        contentHashBuilder?.call(book, absolute) ?? _hash(book, absolute);
    final progress = _progress[book.id];
    final percent = progress?.lastReadPercentage;
    final wasOpened = book.lastReadAt.difference(book.createdAt).inSeconds > 1;
    final relative = p.isAbsolute(book.filePath)
        ? p.basename(book.filePath)
        : book.filePath;

    return BookListItem(
      id: book.id,
      title: book.title,
      relativePath: relative,
      absolutePath: absolute,
      contentHash: hash,
      pageCount: book.pageCount,
      fileSize: book.fileSize,
      createdAt: book.createdAt,
      lastOpenedAt: wasOpened ? book.lastReadAt : null,
      lastPage: progress?.lastPage,
      progressPercent: percent == null
          ? null
          : (percent * 100).clamp(0.0, 100.0).toDouble(),
    );
  }

  String _hash(Book book, String absolutePath) {
    final builder = contentHashBuilder;
    if (builder != null) return builder(book, absolutePath);
    return contentHashForBook(
      bookId: book.id,
      fileSize: book.fileSize,
      modifiedMicroseconds: fileModifiedMicroseconds(absolutePath),
    );
  }

  void _emitView({String? query, LibraryTab? tab, LibrarySort? sort}) {
    if (isClosed) return;
    final nextQuery = query ?? state.query;
    final nextTab = tab ?? state.tab;
    final nextSort = sort ?? state.sort;
    final visible = filterLibraryItems(
      source: _allItems,
      query: nextQuery,
      tab: nextTab,
      sort: nextSort,
    );
    emit(
      state.copyWith(
        status: nextTab == LibraryTab.folders || visible.isNotEmpty
            ? LibraryStatus.ready
            : LibraryStatus.empty,
        items: visible,
        query: nextQuery,
        tab: nextTab,
        sort: nextSort,
        folderPlaceholder: nextTab == LibraryTab.folders,
        totalCount: _allItems.length,
      ),
    );
  }

  void _enqueueImportCover(Book book) {
    final service = coverService;
    if (service == null) return;
    unawaited(_generateCoverAfterImport(book, service));
  }

  Future<void> _generateCoverAfterImport(
    Book book,
    CoverThumbnailService service,
  ) async {
    try {
      final absolute = await pathResolver(book.filePath);
      final handle = service.request(
        CoverRequest(
          bookId: book.id,
          contentHash: _hash(book, absolute),
          absolutePdfPath: absolute,
          targetWidthPx: 384,
        ),
      );
      await handle.future;
    } catch (error, stack) {
      AppLogger.warning(
        'Cover generation failed for ${book.id}: ${error.runtimeType}',
        error: error,
        stackTrace: stack,
      );
    }
  }

  @override
  Future<void> close() {
    _searchTimer?.cancel();
    _booksSubscription?.cancel();
    return super.close();
  }
}
