import 'package:drift/drift.dart';
import 'package:flox/core/database/database.dart';
import 'package:flox/core/database/tables.dart';

part 'sketch_dao.g.dart';

/// DAO for all sketch-related database operations.
///
/// Provides typed access to the [Sketches] table. The [watchSketchesForNotebook]
/// stream drives Riverpod `AsyncNotifier` reactive updates.
@DriftAccessor(tables: [Sketches])
class SketchDao extends DatabaseAccessor<AppDatabase> with _$SketchDaoMixin {
  SketchDao(super.db);

  /// Returns all sketches for a given [notebookId], ordered by [Sketches.orderIndex]
  /// ascending — matching the spec requirement for ordered display.
  Future<List<SketchRecord>> getSketchesForNotebook(int notebookId) {
    return (select(sketches)
          ..where((t) => t.notebookId.equals(notebookId))
          ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
        .get();
  }

  /// Reactive stream version of [getSketchesForNotebook].
  Stream<List<SketchRecord>> watchSketchesForNotebook(int notebookId) {
    return (select(sketches)
          ..where((t) => t.notebookId.equals(notebookId))
          ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
        .watch();
  }

  /// Inserts a sketch record and returns its auto-generated id.
  Future<int> insertSketch(SketchesCompanion companion) {
    return into(sketches).insert(companion);
  }

  /// Gets a single sketch by its id.
  Future<SketchRecord?> getSketchById(int id) {
    return (select(sketches)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  /// Updates the [orderIndex] of a specific sketch by [id].
  Future<void> updateSketchOrder(int id, int newOrderIndex) async {
    await (update(sketches)..where((t) => t.id.equals(id))).write(
      SketchesCompanion(orderIndex: Value(newOrderIndex)),
    );
  }

  /// Deletes a single sketch by [id].
  Future<void> deleteSketch(int id) async {
    await (delete(sketches)..where((t) => t.id.equals(id))).go();
  }
}
