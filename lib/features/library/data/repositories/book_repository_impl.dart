import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_schema.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/models/book.dart';
import '../../domain/repositories/book_repository.dart';

class BookRepositoryImpl implements IBookRepository {
  final AppDatabase database;
  final Uuid _uuid;
  final StreamController<List<Book>> _booksController =
      StreamController<List<Book>>.broadcast();

  BookRepositoryImpl({required this.database, Uuid? uuid})
    : _uuid = uuid ?? const Uuid();

  @override
  Stream<List<Book>> watchBooks() => _booksController.stream;

  Future<void> _publishBooks() async {
    if (!_booksController.hasListener || _booksController.isClosed) return;
    try {
      final books = await getAllBooks();
      if (!_booksController.isClosed) {
        _booksController.add(books);
      }
    } catch (error, stack) {
      if (!_booksController.isClosed) {
        _booksController.addError(error, stack);
      }
    }
  }

  @override
  Future<List<Book>> getAllBooks() async {
    try {
      final db = await database.database;
      final rows = await db.query(
        DatabaseSchema.tableBooks,
        orderBy: 'last_read_at DESC',
      );
      return rows.map((row) => Book.fromMap(row)).toList();
    } catch (e, stack) {
      AppLogger.error('Failed to query all books', error: e, stackTrace: stack);
      throw DatabaseException('Failed to load books from database', details: e);
    }
  }

  @override
  Future<Book?> getBookById(String id) async {
    try {
      final db = await database.database;
      final rows = await db.query(
        DatabaseSchema.tableBooks,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return null;
      return Book.fromMap(rows.first);
    } catch (e, stack) {
      AppLogger.error(
        'Failed to query book by id: $id',
        error: e,
        stackTrace: stack,
      );
      throw DatabaseException('Failed to retrieve book', details: e);
    }
  }

  @override
  Future<Book> importBook({
    required String sourcePath,
    required String fileName,
    required int fileSize,
    String? customTitle,
  }) async {
    try {
      final bookId = _uuid.v4();
      final rawTitle = customTitle?.trim();
      final title = (rawTitle != null && rawTitle.isNotEmpty)
          ? rawTitle
          : p.basenameWithoutExtension(fileName).replaceAll('_', ' ').trim();

      // Determine local storage directory for the imported PDF
      final documentsDir = await _resolveStorageDirectory();
      final booksDir = Directory(p.join(documentsDir.path, 'books'));
      if (!await booksDir.exists()) {
        await booksDir.create(recursive: true);
      }

      final destinationPath = p.join(booksDir.path, '$bookId.pdf');

      // Copy file into managed app storage if source file exists
      final sourceFile = File(sourcePath);
      int finalSize = fileSize;
      if (await sourceFile.exists()) {
        try {
          final copiedFile = await sourceFile.copy(destinationPath);
          finalSize = await copiedFile.length();
        } catch (e) {
          AppLogger.warning(
            'Failed to copy source file: $sourcePath, error: $e',
          );
        }
      } else {
        AppLogger.warning('Source file does not exist on disk: $sourcePath');
      }

      final now = DateTime.now();
      final book = Book(
        id: bookId,
        title: title.isEmpty ? 'Untitled PDF' : title,
        filePath: destinationPath,
        fileSize: finalSize,
        pageCount: 0,
        createdAt: now,
        lastReadAt: now,
      );

      final db = await database.database;
      await db.transaction((txn) async {
        await txn.insert(DatabaseSchema.tableBooks, book.toMap());
        // Initialize default reading progress
        await txn.insert(DatabaseSchema.tableReadingProgress, {
          'book_id': bookId,
          'last_page': 1,
          'last_read_percentage': 0.0,
          'updated_at': now.millisecondsSinceEpoch,
        });
      });

      AppLogger.info(
        'Imported book "${book.title}" ($bookId)',
        tag: 'BookRepository',
      );
      unawaited(_publishBooks());
      return book;
    } catch (e, stack) {
      AppLogger.error(
        'Failed to import book: $fileName',
        error: e,
        stackTrace: stack,
      );
      throw DatabaseException(
        'Failed to import PDF file into library',
        details: e,
      );
    }
  }

  @override
  Future<void> updateBookPageCount(String bookId, int pageCount) async {
    try {
      final db = await database.database;
      await db.update(
        DatabaseSchema.tableBooks,
        {'page_count': pageCount},
        where: 'id = ?',
        whereArgs: [bookId],
      );
      unawaited(_publishBooks());
    } catch (e, stack) {
      AppLogger.error(
        'Failed to update page count for book: $bookId',
        error: e,
        stackTrace: stack,
      );
      throw DatabaseException('Failed to update page count', details: e);
    }
  }

  @override
  Future<void> updateLastReadTime(String bookId) async {
    try {
      final db = await database.database;
      await db.update(
        DatabaseSchema.tableBooks,
        {'last_read_at': DateTime.now().millisecondsSinceEpoch},
        where: 'id = ?',
        whereArgs: [bookId],
      );
      unawaited(_publishBooks());
    } catch (e, stack) {
      AppLogger.error(
        'Failed to update last read time for book: $bookId',
        error: e,
        stackTrace: stack,
      );
      throw DatabaseException('Failed to update reading timestamp', details: e);
    }
  }

  @override
  Future<void> updateBookTitle(String bookId, String title) async {
    try {
      final db = await database.database;
      await db.update(
        DatabaseSchema.tableBooks,
        {'title': title},
        where: 'id = ?',
        whereArgs: [bookId],
      );
      unawaited(_publishBooks());
    } catch (e, stack) {
      AppLogger.error(
        'Failed to rename book: $bookId',
        error: e,
        stackTrace: stack,
      );
      throw DatabaseException('Failed to rename book', details: e);
    }
  }

  @override
  Future<void> deleteBook(String id) async {
    try {
      final book = await getBookById(id);
      if (book != null) {
        final file = File(book.filePath);
        if (await file.exists()) {
          try {
            await file.delete();
          } catch (e) {
            AppLogger.warning(
              'Failed to delete physical file: ${book.filePath}',
            );
          }
        }
      }

      final db = await database.database;
      // Foreign key cascade in SQLite handles deletion of child records
      await db.delete(
        DatabaseSchema.tableBooks,
        where: 'id = ?',
        whereArgs: [id],
      );
      AppLogger.info(
        'Deleted book $id and its cascading records',
        tag: 'BookRepository',
      );
      unawaited(_publishBooks());
    } catch (e, stack) {
      AppLogger.error('Failed to delete book $id', error: e, stackTrace: stack);
      throw DatabaseException('Failed to delete book from library', details: e);
    }
  }

  Future<Directory> _resolveStorageDirectory() async {
    try {
      return await getApplicationDocumentsDirectory();
    } catch (_) {
      // Fallback for tests
      return Directory.systemTemp;
    }
  }
}
