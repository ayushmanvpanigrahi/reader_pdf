import 'dart:io';

import 'package:get_it/get_it.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/database/app_database.dart';
import '../../core/network/dio_client.dart';
import '../../core/security/secure_storage_service.dart';
import '../../features/library/data/cover/pdfrx_cover_thumbnail_service.dart';
import '../../features/library/data/cover/thumbnail_queue.dart';
import '../../features/library/data/repositories/book_repository_impl.dart';
import '../../features/library/data/repositories/reading_progress_repository_impl.dart';
import '../../features/library/domain/cover/cover_thumbnail_service.dart';
import '../../features/library/domain/repositories/book_repository.dart';
import '../../features/library/domain/repositories/reading_progress_repository.dart';
import '../../features/library/presentation/cubit/library_cubit.dart';
import '../../features/ocr/data/services/ml_kit_ocr_service.dart';
import '../../features/ocr/domain/services/pdf_ocr_service.dart';
import '../../features/pdf_reader/presentation/cubit/pdf_reader_cubit.dart';
import '../../features/text_selection/data/services/text_extraction_service_impl.dart';
import '../../features/text_selection/domain/services/text_extraction_service.dart';
import '../../features/text_selection/presentation/cubit/text_selection_cubit.dart';
import '../theme/app_theme_cubit.dart';

final getIt = GetIt.instance;

/// Sets up service locator and dependency injection.
///
/// Accepts optional pre-configured instances for headless testing or mocking.
Future<void> setupInjection({
  AppDatabase? database,
  ISecureStorageService? secureStorage,
  SharedPreferences? sharedPreferences,
  DioClient? dioClient,
  IBookRepository? bookRepository,
  IReadingProgressRepository? progressRepository,
  LibraryCubit? libraryCubit,
  CoverThumbnailService? coverThumbnailService,
}) async {
  // SharedPreferences
  if (!getIt.isRegistered<SharedPreferences>()) {
    final prefs = sharedPreferences ?? await SharedPreferences.getInstance();
    getIt.registerSingleton<SharedPreferences>(prefs);
  }

  // Secure Storage
  if (!getIt.isRegistered<ISecureStorageService>()) {
    getIt.registerLazySingleton<ISecureStorageService>(
      () => secureStorage ?? SecureStorageService(),
    );
  }

  // Local Database
  if (!getIt.isRegistered<AppDatabase>()) {
    getIt.registerLazySingleton<AppDatabase>(() => database ?? AppDatabase());
  }

  // Network / HTTP Client
  if (!getIt.isRegistered<DioClient>()) {
    getIt.registerLazySingleton<DioClient>(() => dioClient ?? DioClient());
  }

  // Theme Cubit
  if (!getIt.isRegistered<AppThemeCubit>()) {
    getIt.registerFactory<AppThemeCubit>(
      () => AppThemeCubit(prefs: getIt<SharedPreferences>()),
    );
  }

  // Repositories
  if (!getIt.isRegistered<IBookRepository>()) {
    getIt.registerLazySingleton<IBookRepository>(
      () =>
          bookRepository ?? BookRepositoryImpl(database: getIt<AppDatabase>()),
    );
  }

  if (!getIt.isRegistered<IReadingProgressRepository>()) {
    getIt.registerLazySingleton<IReadingProgressRepository>(
      () =>
          progressRepository ??
          ReadingProgressRepositoryImpl(database: getIt<AppDatabase>()),
    );
  }

  // Covers: one shared queue and cache, screen-scoped consumers.
  if (!getIt.isRegistered<CoverThumbnailService>()) {
    getIt.registerSingleton<CoverThumbnailService>(
      coverThumbnailService ??
          PdfrxCoverThumbnailService(
            cacheDirectory: await _coverCacheDirectory(),
            queue: ThumbnailQueue(maxConcurrent: 2),
          ),
    );
  }

  // Feature Cubits
  if (!getIt.isRegistered<LibraryCubit>()) {
    getIt.registerFactory<LibraryCubit>(
      () =>
          libraryCubit ??
          LibraryCubit(
            bookRepository: getIt<IBookRepository>(),
            progressRepository: getIt<IReadingProgressRepository>(),
            coverService: getIt<CoverThumbnailService>(),
          ),
    );
  }

  if (!getIt.isRegistered<PdfReaderCubit>()) {
    getIt.registerFactory<PdfReaderCubit>(
      () => PdfReaderCubit(
        bookRepository: getIt<IBookRepository>(),
        progressRepository: getIt<IReadingProgressRepository>(),
      ),
    );
  }

  // OCR and Text Extraction Services
  if (!getIt.isRegistered<IPdfOcrService>()) {
    getIt.registerLazySingleton<IPdfOcrService>(() => MlKitOcrService());
  }

  if (!getIt.isRegistered<ITextExtractionService>()) {
    getIt.registerLazySingleton<ITextExtractionService>(
      () => TextExtractionServiceImpl(ocrService: getIt<IPdfOcrService>()),
    );
  }

  if (!getIt.isRegistered<TextSelectionCubit>()) {
    getIt.registerFactory<TextSelectionCubit>(
      () => TextSelectionCubit(
        extractionService: getIt<ITextExtractionService>(),
      ),
    );
  }
}

Future<Directory> _coverCacheDirectory() async {
  try {
    return await getApplicationCacheDirectory();
  } catch (_) {
    return Directory.systemTemp;
  }
}

/// Reset dependency injection for isolated testing.
Future<void> resetInjection() async {
  if (getIt.isRegistered<IPdfOcrService>()) {
    await getIt<IPdfOcrService>().dispose();
  }
  await getIt.reset();
}
