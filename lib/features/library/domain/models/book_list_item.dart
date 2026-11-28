import 'package:equatable/equatable.dart';

/// Read-optimised view model for one card in the library grid.
///
/// [relativePath] is the only path suitable for persistence; [absolutePath] is
/// resolved at runtime and never written back to the database.
final class BookListItem extends Equatable {
  const BookListItem({
    required this.id,
    required this.title,
    required this.relativePath,
    required this.absolutePath,
    required this.contentHash,
    required this.pageCount,
    required this.fileSize,
    required this.createdAt,
    this.lastOpenedAt,
    this.lastPage,
    this.progressPercent,
  });

  final String id;
  final String title;
  final String relativePath;
  final String absolutePath;
  final String contentHash;
  final int pageCount;
  final int fileSize;
  final DateTime createdAt;
  final DateTime? lastOpenedAt;
  final int? lastPage;
  final double? progressPercent;

  bool get isRead => lastOpenedAt != null;

  String? get lastOpenedLabel {
    final opened = lastOpenedAt;
    if (opened == null) return null;
    final days = DateTime.now().difference(opened).inDays;
    if (days <= 0) return 'Today';
    if (days == 1) return 'Yesterday';
    if (days < 7) return '$days days ago';
    final weeks = days ~/ 7;
    if (weeks < 5) return weeks == 1 ? '1 week ago' : '$weeks weeks ago';
    final months = days ~/ 30;
    if (months < 12) return months == 1 ? '1 month ago' : '$months months ago';
    final years = days ~/ 365;
    return years == 1 ? '1 year ago' : '$years years ago';
  }

  String get semanticsProgress {
    final percent = progressPercent;
    if (percent == null) return 'Not opened yet';
    final rounded = percent.round().clamp(0, 100);
    final page = lastPage == null ? '' : ', page $lastPage';
    return '$rounded% read$page';
  }

  @override
  List<Object?> get props => [
    id,
    title,
    relativePath,
    absolutePath,
    contentHash,
    pageCount,
    fileSize,
    createdAt,
    lastOpenedAt,
    lastPage,
    progressPercent,
  ];
}
