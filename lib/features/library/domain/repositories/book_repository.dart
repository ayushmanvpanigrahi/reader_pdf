import '../models/book.dart';

abstract class IBookRepository {
  Future<List<Book>> getAllBooks();

  /// Emits the current book list whenever books are imported, renamed,
  /// updated or deleted. The app uses sqflite (not Drift), so this stream is
  /// published from repository mutations instead of a database watcher.
  Stream<List<Book>> watchBooks();

  Future<Book?> getBookById(String id);
  Future<Book> importBook({
    required String sourcePath,
    required String fileName,
    required int fileSize,
    String? customTitle,
  });
  Future<void> updateBookPageCount(String bookId, int pageCount);
  Future<void> updateLastReadTime(String bookId);
  Future<void> updateBookTitle(String bookId, String title);
  Future<void> deleteBook(String id);
}
