import 'package:drift/drift.dart';
import 'package:flox/core/database/database.dart';
import 'package:flox/core/database/tables.dart';

part 'notebook_dao.g.dart';

/// DAO for all notebook-related database operations.
///
/// Provides typed access to the [Notebooks] table. The [watchAllNotebooks]
/// stream drives Riverpod `AsyncNotifier` reactive updates.
@DriftAccessor(tables: [Notebooks])
class NotebookDao extends DatabaseAccessor<AppDatabase>
    with _$NotebookDaoMixin {
  NotebookDao(super.db);

  /// Returns all notebooks ordered by [Notebooks.createdAt] descending
  /// (newest first), matching the spec requirement.
  Future<List<Notebook>> getAllNotebooks() {
    return (select(notebooks)
          ..orderBy([
            (t) => OrderingTerm.desc(t.createdAt),
          ]))
        .get();
  }

  /// Reactive stream version of [getAllNotebooks].
  /// Emits a new list whenever the notebooks table changes.
  Stream<List<Notebook>> watchAllNotebooks() {
    return (select(notebooks)
          ..orderBy([
            (t) => OrderingTerm.desc(t.createdAt),
          ]))
        .watch();
  }

  /// Inserts a notebook and returns its auto-generated id.
  Future<int> insertNotebook(NotebooksCompanion companion) {
    return into(notebooks).insert(companion);
  }

  /// Gets a single notebook by its id.
  Future<Notebook?> getNotebookById(int id) {
    return (select(notebooks)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  /// Updates an existing notebook.
  Future<bool> updateNotebook(NotebooksCompanion companion) {
    return update(notebooks).replace(companion);
  }

  /// Deletes the notebook with the given [id].
  /// The CASCADE constraint in the database automatically removes
  /// all associated sketches.
  Future<void> deleteNotebook(int id) async {
    await (delete(notebooks)..where((t) => t.id.equals(id))).go();
  }
}
