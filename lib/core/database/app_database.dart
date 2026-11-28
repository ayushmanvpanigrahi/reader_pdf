import 'dart:async';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' hide DatabaseException;

import '../errors/app_exception.dart';
import '../utils/app_logger.dart';
import 'database_schema.dart';

class AppDatabase {
  Database? _database;
  final DatabaseFactory? factory;
  final String? customPath;

  AppDatabase({this.factory, this.customPath});

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    try {
      final dbPath = customPath ?? await _resolveDatabasePath();
      final dbFactory = factory ?? databaseFactory;

      AppLogger.info('Opening database at $dbPath', tag: 'AppDatabase');

      return await dbFactory.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: DatabaseSchema.version,
          onConfigure: (db) async {
            // Enable SQLite foreign key constraints
            await db.execute('PRAGMA foreign_keys = ON;');
          },
          onCreate: (db, version) async {
            AppLogger.info(
              'Creating database tables (version $version)...',
              tag: 'AppDatabase',
            );
            final batch = db.batch();
            for (final statement in DatabaseSchema.createTableStatements) {
              batch.execute(statement);
            }
            for (final indexStatement in DatabaseSchema.createIndexStatements) {
              batch.execute(indexStatement);
            }
            await batch.commit(noResult: true);
            AppLogger.info(
              'Database tables created successfully.',
              tag: 'AppDatabase',
            );
          },
          onUpgrade: (db, oldVersion, newVersion) async {
            AppLogger.info(
              'Upgrading database from $oldVersion to $newVersion',
              tag: 'AppDatabase',
            );
            // Future migrations will be added here
          },
        ),
      );
    } catch (e, stack) {
      AppLogger.error(
        'Failed to initialize database',
        error: e,
        stackTrace: stack,
      );
      throw DatabaseException(
        'Failed to initialize local database',
        details: e,
      );
    }
  }

  Future<String> _resolveDatabasePath() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      return p.join(appDir.path, DatabaseSchema.databaseName);
    } catch (_) {
      // Fallback for headless tests / test environments where path_provider is not mocked
      return inMemoryDatabasePath;
    }
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
