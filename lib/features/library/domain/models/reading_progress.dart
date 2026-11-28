import 'package:equatable/equatable.dart';

/// Tracks current reading position and completion percentage for a book.
class ReadingProgress extends Equatable {
  final String bookId;
  final int lastPage;
  final double lastReadPercentage;
  final DateTime updatedAt;

  const ReadingProgress({
    required this.bookId,
    this.lastPage = 1,
    this.lastReadPercentage = 0.0,
    required this.updatedAt,
  });

  ReadingProgress copyWith({
    String? bookId,
    int? lastPage,
    double? lastReadPercentage,
    DateTime? updatedAt,
  }) {
    return ReadingProgress(
      bookId: bookId ?? this.bookId,
      lastPage: lastPage ?? this.lastPage,
      lastReadPercentage: lastReadPercentage ?? this.lastReadPercentage,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'book_id': bookId,
      'last_page': lastPage,
      'last_read_percentage': lastReadPercentage,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory ReadingProgress.fromMap(Map<String, dynamic> map) {
    return ReadingProgress(
      bookId: map['book_id'] as String,
      lastPage: (map['last_page'] as int?) ?? 1,
      lastReadPercentage: ((map['last_read_percentage'] as num?) ?? 0.0)
          .toDouble(),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
    );
  }

  @override
  List<Object?> get props => [bookId, lastPage, lastReadPercentage, updatedAt];
}
