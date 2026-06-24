import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flox/core/database/database.dart';
import 'package:flox/core/database/notebook_dao.dart';
import 'package:flox/core/database/sketch_dao.dart';

AppDatabase createTestDatabase() {
  return AppDatabase(NativeDatabase.memory());
}

void main() {
  late AppDatabase db;
  late NotebookDao notebookDao;
  late SketchDao sketchDao;

  setUp(() {
    db = createTestDatabase();
    notebookDao = NotebookDao(db);
    sketchDao = SketchDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('NotebookDao', () {
    test(
      'getAllNotebooks returns empty list when no notebooks exist',
      () async {
        final result = await notebookDao.getAllNotebooks();
        expect(result, isEmpty);
      },
    );

    test(
      'getAllNotebooks returns notebooks ordered by createdAt descending',
      () async {
        // Use explicit createdAt values to guarantee deterministic ordering
        final older = DateTime(2026, 1, 1);
        final newer = DateTime(2026, 6, 1);

        await notebookDao.insertNotebook(
          NotebooksCompanion(
            title: const Value('Notebook A'),
            createdAt: Value(older),
          ),
        );
        await notebookDao.insertNotebook(
          NotebooksCompanion(
            title: const Value('Notebook B'),
            createdAt: Value(newer),
          ),
        );

        final result = await notebookDao.getAllNotebooks();

        expect(result.length, 2);
        // Newest first (Notebook B has later createdAt)
        expect(result.first.title, 'Notebook B');
        expect(result.last.title, 'Notebook A');
      },
    );

    test('insertNotebook returns auto-incremented id', () async {
      final id1 = await notebookDao.insertNotebook(
        const NotebooksCompanion(title: Value('First')),
      );
      final id2 = await notebookDao.insertNotebook(
        const NotebooksCompanion(title: Value('Second')),
      );

      expect(id2, greaterThan(id1));
    });

    test('deleteNotebook removes the record', () async {
      final id = await notebookDao.insertNotebook(
        const NotebooksCompanion(title: Value('To Delete')),
      );

      await notebookDao.deleteNotebook(id);

      final remaining = await notebookDao.getAllNotebooks();
      expect(remaining, isEmpty);
    });

    test('watchAllNotebooks emits updated list after insert', () async {
      // Verify the stream emits first with empty, then with one notebook
      final stream = notebookDao.watchAllNotebooks();

      final firstEmission = await stream.first;
      expect(firstEmission, isEmpty);

      await notebookDao.insertNotebook(
        const NotebooksCompanion(title: Value('Streamed Notebook')),
      );

      final secondEmission = await stream.first;
      expect(secondEmission.length, 1);
      expect(secondEmission.first.title, 'Streamed Notebook');
    });
  });

  group('SketchDao', () {
    late int notebookId;

    setUp(() async {
      notebookId = await notebookDao.insertNotebook(
        const NotebooksCompanion(title: Value('Test Notebook')),
      );
    });

    test(
      'getSketchesForNotebook returns empty list when no sketches exist',
      () async {
        final result = await sketchDao.getSketchesForNotebook(notebookId);
        expect(result, isEmpty);
      },
    );

    test(
      'getSketchesForNotebook returns sketches ordered by orderIndex',
      () async {
        await sketchDao.insertSketch(
          SketchesCompanion.insert(
            notebookId: notebookId,
            imagePath: '/sketches/p2.jpg',
            orderIndex: 2,
          ),
        );
        await sketchDao.insertSketch(
          SketchesCompanion.insert(
            notebookId: notebookId,
            imagePath: '/sketches/p0.jpg',
            orderIndex: 0,
          ),
        );

        final result = await sketchDao.getSketchesForNotebook(notebookId);

        expect(result.length, 2);
        expect(result[0].orderIndex, 0);
        expect(result[1].orderIndex, 2);
      },
    );

    test('insertSketch assigns correct notebookId and imagePath', () async {
      final id = await sketchDao.insertSketch(
        SketchesCompanion.insert(
          notebookId: notebookId,
          imagePath: '/sketches/page1.jpg',
          orderIndex: 0,
        ),
      );

      final result = await sketchDao.getSketchesForNotebook(notebookId);
      expect(result.length, 1);
      expect(result.first.id, id);
      expect(result.first.imagePath, '/sketches/page1.jpg');
    });

    test('updateSketchOrder persists the new orderIndex', () async {
      final id = await sketchDao.insertSketch(
        SketchesCompanion.insert(
          notebookId: notebookId,
          imagePath: '/sketches/p1.jpg',
          orderIndex: 0,
        ),
      );

      await sketchDao.updateSketchOrder(id, 5);

      final result = await sketchDao.getSketchesForNotebook(notebookId);
      expect(result.first.orderIndex, 5);
    });

    test('deleteSketch removes the record', () async {
      final id = await sketchDao.insertSketch(
        SketchesCompanion.insert(
          notebookId: notebookId,
          imagePath: '/sketches/gone.jpg',
          orderIndex: 0,
        ),
      );

      await sketchDao.deleteSketch(id);

      final remaining = await sketchDao.getSketchesForNotebook(notebookId);
      expect(remaining, isEmpty);
    });

    test('watchSketchesForNotebook emits updated list after insert', () async {
      final stream = sketchDao.watchSketchesForNotebook(notebookId);

      final firstEmission = await stream.first;
      expect(firstEmission, isEmpty);

      await sketchDao.insertSketch(
        SketchesCompanion.insert(
          notebookId: notebookId,
          imagePath: '/sketches/watch.jpg',
          orderIndex: 0,
        ),
      );

      final secondEmission = await stream.first;
      expect(secondEmission.length, 1);
      expect(secondEmission.first.imagePath, '/sketches/watch.jpg');
    });
  });
}
