import 'package:drift/drift.dart' show OrderingTerm;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flox/core/database/database.dart';

/// Helper to build a fresh in-memory database for each test.
AppDatabase createTestDatabase() {
  return AppDatabase(NativeDatabase.memory());
}

void main() {
  group('AppDatabase schema', () {
    late AppDatabase db;

    setUp(() {
      db = createTestDatabase();
    });

    tearDown(() async {
      await db.close();
    });

    // --- Notebooks table ---

    test('inserts a notebook and retrieves it by id', () async {
      final id = await db.into(db.notebooks).insert(
            NotebooksCompanion.insert(title: 'Design Notebook'),
          );

      final notebook = await (db.select(db.notebooks)
            ..where((t) => t.id.equals(id)))
          .getSingle();

      expect(notebook.id, id);
      expect(notebook.title, 'Design Notebook');
      expect(notebook.coverImagePath, isNull);
    });

    test('inserts two notebooks and retrieves both', () async {
      await db.into(db.notebooks).insert(
            NotebooksCompanion.insert(title: 'Notebook A'),
          );
      await db.into(db.notebooks).insert(
            NotebooksCompanion.insert(title: 'Notebook B'),
          );

      final all = await db.select(db.notebooks).get();
      expect(all.length, 2);
      expect(all.map((n) => n.title), containsAll(['Notebook A', 'Notebook B']));
    });

    test('inserts notebook with cover image path', () async {
      final id = await db.into(db.notebooks).insert(
            NotebooksCompanion.insert(
              title: 'Covered Notebook',
              coverImagePath: const Value('/path/to/cover.jpg'),
            ),
          );

      final notebook = await (db.select(db.notebooks)
            ..where((t) => t.id.equals(id)))
          .getSingle();

      expect(notebook.coverImagePath, '/path/to/cover.jpg');
    });

    // --- Sketches table ---

    test('inserts a sketch linked to a notebook', () async {
      final notebookId = await db.into(db.notebooks).insert(
            NotebooksCompanion.insert(title: 'My Notebook'),
          );

      final sketchId = await db.into(db.sketches).insert(
            SketchesCompanion.insert(
              notebookId: notebookId,
              imagePath: '/sketches/p1.jpg',
              orderIndex: 0,
            ),
          );

      final sketch = await (db.select(db.sketches)
            ..where((t) => t.id.equals(sketchId)))
          .getSingle();

      expect(sketch.notebookId, notebookId);
      expect(sketch.imagePath, '/sketches/p1.jpg');
      expect(sketch.orderIndex, 0);
    });

    test('inserts multiple sketches with consecutive order indexes', () async {
      final notebookId = await db.into(db.notebooks).insert(
            NotebooksCompanion.insert(title: 'Multi-Sketch Notebook'),
          );

      for (var i = 0; i < 3; i++) {
        await db.into(db.sketches).insert(
              SketchesCompanion.insert(
                notebookId: notebookId,
                imagePath: '/sketches/p$i.jpg',
                orderIndex: i,
              ),
            );
      }

      final sketches = await (db.select(db.sketches)
            ..where((t) => t.notebookId.equals(notebookId))
            ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
          .get();

      expect(sketches.length, 3);
      expect(sketches[0].orderIndex, 0);
      expect(sketches[1].orderIndex, 1);
      expect(sketches[2].orderIndex, 2);
    });

    // --- Cascade delete ---

    test('deleting a notebook cascades to its sketches', () async {
      final notebookId = await db.into(db.notebooks).insert(
            NotebooksCompanion.insert(title: 'To Be Deleted'),
          );

      await db.into(db.sketches).insert(
            SketchesCompanion.insert(
              notebookId: notebookId,
              imagePath: '/sketches/orphan.jpg',
              orderIndex: 0,
            ),
          );

      // Verify sketch exists before deletion
      final before = await (db.select(db.sketches)
            ..where((t) => t.notebookId.equals(notebookId)))
          .get();
      expect(before.length, 1);

      // Delete the notebook — cascade should remove the sketch
      await (db.delete(db.notebooks)
            ..where((t) => t.id.equals(notebookId)))
          .go();

      final after = await (db.select(db.sketches)
            ..where((t) => t.notebookId.equals(notebookId)))
          .get();
      expect(after, isEmpty);
    });

    test('deleting notebook with no sketches does not error', () async {
      final notebookId = await db.into(db.notebooks).insert(
            NotebooksCompanion.insert(title: 'Empty Notebook'),
          );

      await (db.delete(db.notebooks)
            ..where((t) => t.id.equals(notebookId)))
          .go();

      final remaining = await db.select(db.notebooks).get();
      expect(remaining, isEmpty);
    });
  });
}
