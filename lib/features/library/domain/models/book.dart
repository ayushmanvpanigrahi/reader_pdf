import 'package:equatable/equatable.dart';

/// Represents an imported PDF document in the library.
class Book extends Equatable {
  final String id;
  final String title;
  final String filePath;
  final int fileSize;
  final int pageCount;
  final String? coverImagePath;
  final DateTime createdAt;
  final DateTime lastReadAt;

  const Book({
    required this.id,
    required this.title,
    required this.filePath,
    required this.fileSize,
    this.pageCount = 0,
    this.coverImagePath,
    required this.createdAt,
    required this.lastReadAt,
  });

  Book copyWith({
    String? id,
    String? title,
    String? filePath,
    int? fileSize,
    int? pageCount,
    String? coverImagePath,
    DateTime? createdAt,
    DateTime? lastReadAt,
  }) {
    return Book(
      id: id ?? this.id,
      title: title ?? this.title,
      filePath: filePath ?? this.filePath,
      fileSize: fileSize ?? this.fileSize,
      pageCount: pageCount ?? this.pageCount,
      coverImagePath: coverImagePath ?? this.coverImagePath,
      createdAt: createdAt ?? this.createdAt,
      lastReadAt: lastReadAt ?? this.lastReadAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'file_path': filePath,
      'file_size': fileSize,
      'page_count': pageCount,
      'cover_image_path': coverImagePath,
      'created_at': createdAt.millisecondsSinceEpoch,
      'last_read_at': lastReadAt.millisecondsSinceEpoch,
    };
  }

  factory Book.fromMap(Map<String, dynamic> map) {
    return Book(
      id: map['id'] as String,
      title: map['title'] as String,
      filePath: map['file_path'] as String,
      fileSize: map['file_size'] as int,
      pageCount: (map['page_count'] as int?) ?? 0,
      coverImagePath: map['cover_image_path'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      lastReadAt: DateTime.fromMillisecondsSinceEpoch(
        map['last_read_at'] as int,
      ),
    );
  }

  @override
  List<Object?> get props => [
    id,
    title,
    filePath,
    fileSize,
    pageCount,
    coverImagePath,
    createdAt,
    lastReadAt,
  ];
}
