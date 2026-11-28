import 'dart:async';

import 'package:pdf_reader/features/library/domain/cover/cover_thumbnail_service.dart';
import 'package:pdf_reader/features/library/domain/models/book.dart';
import 'package:pdf_reader/features/library/domain/models/reading_progress.dart';
import 'package:pdf_reader/features/library/domain/repositories/book_repository.dart';
import 'package:pdf_reader/features/library/domain/repositories/reading_progress_repository.dart';

class FakeBookRepository implements IBookRepository {
  FakeBookRepository({List<Book>? books})
    : _books = List<Book>.of(books ?? <Book>[]);

  final List<Book> _books;
  final StreamController<List<Book>> _controller =
      StreamController<List<Book>>.broadcast();

  bool failLoad = false;
  Future<List<Book>> Function()? loadOverride;

  @override
  Future<List<Book>> getAllBooks() async {
    final override = loadOverride;
    if (override != null) return override();
    if (failLoad) throw StateError('database unavailable');
    return List<Book>.unmodifiable(_books);
  }

  @override
  Stream<List<Book>> watchBooks() => _controller.stream;

  @override
  Future<Book?> getBookById(String id) async {
    for (final book in _books) {
      if (book.id == id) return book;
    }
    return null;
  }

  @override
  Future<Book> importBook({
    required String sourcePath,
    required String fileName,
    required int fileSize,
    String? customTitle,
  }) async {
    final now = DateTime.now();
    final trimmed = customTitle?.trim();
    final book = Book(
      id: 'new-${_books.length}',
      title: (trimmed != null && trimmed.isNotEmpty) ? trimmed : fileName,
      filePath: sourcePath,
      fileSize: fileSize,
      createdAt: now,
      lastReadAt: now,
    );
    _books.add(book);
    _publish();
    return book;
  }

  @override
  Future<void> updateBookPageCount(String bookId, int pageCount) async {
    final index = _index(bookId);
    if (index != null) {
      _books[index] = _books[index].copyWith(pageCount: pageCount);
      _publish();
    }
  }

  @override
  Future<void> updateLastReadTime(String bookId) async {
    final index = _index(bookId);
    if (index != null) {
      _books[index] = _books[index].copyWith(lastReadAt: DateTime.now());
      _publish();
    }
  }

  @override
  Future<void> updateBookTitle(String bookId, String title) async {
    final index = _index(bookId);
    if (index != null) {
      _books[index] = _books[index].copyWith(title: title);
      _publish();
    }
  }

  @override
  Future<void> deleteBook(String id) async {
    _books.removeWhere((book) => book.id == id);
    _publish();
  }

  void _publish() => _controller.add(List<Book>.unmodifiable(_books));

  int? _index(String id) {
    for (var i = 0; i < _books.length; i++) {
      if (_books[i].id == id) return i;
    }
    return null;
  }
}

class FakeProgressRepository implements IReadingProgressRepository {
  FakeProgressRepository({Map<String, ReadingProgress>? progress})
    : _progress = Map<String, ReadingProgress>.of(progress ?? const {});

  final Map<String, ReadingProgress> _progress;

  @override
  Future<ReadingProgress?> getProgress(String bookId) async =>
      _progress[bookId];

  @override
  Future<void> saveProgress({
    required String bookId,
    required int page,
    required double percentage,
  }) async {
    _progress[bookId] = ReadingProgress(
      bookId: bookId,
      lastPage: page,
      lastReadPercentage: percentage,
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<Map<String, ReadingProgress>> getAllProgress() async =>
      Map<String, ReadingProgress>.of(_progress);
}

/// Deterministic cover service for cubit/widget tests.
class FakeCoverService implements CoverThumbnailService {
  final List<CoverRequest> requests = <CoverRequest>[];
  final List<CoverRequest> cancelled = <CoverRequest>[];
  final List<String> deleted = <String>[];
  final Map<String, Completer<CoverResult>> completers =
      <String, Completer<CoverResult>>{};

  CoverResult Function(CoverRequest request)? resultFor;

  /// When true, requests stay pending until [complete] is called.
  bool pending = false;

  @override
  CoverHandle request(CoverRequest request) {
    requests.add(request);
    final completer = Completer<CoverResult>();
    if (pending) {
      completers[request.bookId] = completer;
    } else {
      completer.complete(
        resultFor?.call(request) ??
            const CoverUnavailable(CoverFailureReason.unknown),
      );
    }
    return CoverHandle(completer.future, () {
      cancelled.add(request);
      if (!completer.isCompleted) {
        completer.complete(
          const CoverUnavailable(CoverFailureReason.cancelled),
        );
      }
    });
  }

  void complete(String bookId, CoverResult result) {
    final completer = completers.remove(bookId);
    if (completer != null && !completer.isCompleted) {
      completer.complete(result);
    }
  }

  @override
  Future<void> deleteCoversForBook(String bookId) async {
    deleted.add(bookId);
  }
}
