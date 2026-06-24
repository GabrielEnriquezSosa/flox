import 'package:flutter/foundation.dart';

/// Domain entity representing a single sketch page within a notebook.
///
/// This is a pure domain class. Sketches are ordered by [orderIndex]
/// and reference their physical image via [imagePath] (local file system path).
@immutable
class SketchEntity {
  const SketchEntity({
    required this.id,
    required this.notebookId,
    required this.imagePath,
    required this.orderIndex,
    required this.createdAt,
  });

  final int id;
  final int notebookId;
  final String imagePath;
  final int orderIndex;
  final DateTime createdAt;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SketchEntity &&
        other.id == id &&
        other.notebookId == notebookId &&
        other.imagePath == imagePath &&
        other.orderIndex == orderIndex &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode =>
      Object.hash(id, notebookId, imagePath, orderIndex, createdAt);

  @override
  String toString() =>
      'SketchEntity(id: $id, notebookId: $notebookId, imagePath: $imagePath, orderIndex: $orderIndex, createdAt: $createdAt)';
}
