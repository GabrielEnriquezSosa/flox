import 'package:flutter/foundation.dart';

/// Domain entity representing a notebook.
///
/// This is a pure domain class with no framework or persistence awareness.
/// It encapsulates all data that identifies a notebook at the domain level.
@immutable
class NotebookEntity {
  const NotebookEntity({
    required this.id,
    required this.title,
    required this.coverImagePath,
    required this.createdAt,
  });

  final int id;
  final String title;
  final String? coverImagePath;
  final DateTime createdAt;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NotebookEntity &&
        other.id == id &&
        other.title == title &&
        other.coverImagePath == coverImagePath &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(id, title, coverImagePath, createdAt);

  @override
  String toString() =>
      'NotebookEntity(id: $id, title: $title, coverImagePath: $coverImagePath, createdAt: $createdAt)';
}
