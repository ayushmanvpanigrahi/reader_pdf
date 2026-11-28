import 'package:sqflite/sqflite.dart' hide DatabaseException;

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_schema.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/models/reading_progress.dart';
import '../../domain/repositories/reading_progress_repository.dart';

class ReadingProgressRepositoryImpl implements IReadingProgressRepository {
  final AppDatabase database;

  ReadingProgressRepositoryImpl({required this.database});

  @override
  Future<ReadingProgress?> getProgress(String bookId) async {
    try {
      final db = await database.database;
      final rows = await db.query(
        DatabaseSchema.tableReadingProgress,
        where: 'book_id = ?',
        whereArgs: [bookId],
        limit: 1,
      );
      if (rows.isEmpty) return null;
      return ReadingProgress.fromMap(rows.first);
    } catch (e, stack) {
      AppLogger.error(
        'Failed to get reading progress for book: $bookId',
        error: e,
        stackTrace: stack,
      );
      throw DatabaseException(
        'Failed to retrieve reading progress',
        details: e,
      );
    }
  }

  @override
  Future<void> saveProgress({
    required String bookId,
    required int page,
    required double percentage,
  }) async {
    try {
      final now = DateTime.now();
      final progress = ReadingProgress(
        bookId: bookId,
        lastPage: page,
        lastReadPercentage: percentage.clamp(0.0, 1.0),
        updatedAt: now,
      );

      final db = await database.database;
      await db.transaction((txn) async {
        await txn.insert(
          DatabaseSchema.tableReadingProgress,
          progress.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        // Also update book last_read_at
        await txn.update(
          DatabaseSchema.tableBooks,
          {'last_read_at': now.millisecondsSinceEpoch},
          where: 'id = ?',
          whereArgs: [bookId],
        );
      });
    } catch (e, stack) {
      AppLogger.error(
        'Failed to save progress for book: $bookId',
        error: e,
        stackTrace: stack,
      );
      throw DatabaseException('Failed to persist reading progress', details: e);
    }
  }

  @override
  Future<Map<String, ReadingProgress>> getAllProgress() async {
    try {
      final db = await database.database;
      final rows = await db.query(DatabaseSchema.tableReadingProgress);
      final map = <String, ReadingProgress>{};
      for (final row in rows) {
        final progress = ReadingProgress.fromMap(row);
        map[progress.bookId] = progress;
      }
      return map;
    } catch (e, stack) {
      AppLogger.error(
        'Failed to get all reading progress',
        error: e,
        stackTrace: stack,
      );
      throw DatabaseException(
        'Failed to load reading progress map',
        details: e,
      );
    }
  }
}
