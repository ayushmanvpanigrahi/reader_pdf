import '../models/reading_progress.dart';

abstract class IReadingProgressRepository {
  Future<ReadingProgress?> getProgress(String bookId);
  Future<void> saveProgress({
    required String bookId,
    required int page,
    required double percentage,
  });
  Future<Map<String, ReadingProgress>> getAllProgress();
}
