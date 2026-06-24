// ignore_for_file: prefer_const_constructors
import 'package:flutter_test/flutter_test.dart';
import 'package:flox/features/notebooks/domain/entities/notebook_entity.dart';
import 'package:flox/features/sketches/domain/entities/sketch_entity.dart';

void main() {
  group('NotebookEntity', () {
    final now = DateTime(2026, 1, 1, 12, 0, 0);

    test('creates entity with all required fields', () {
      final entity = NotebookEntity(
        id: 1,
        title: 'My Notebook',
        coverImagePath: '/images/cover.jpg',
        createdAt: now,
      );

      expect(entity.id, 1);
      expect(entity.title, 'My Notebook');
      expect(entity.coverImagePath, '/images/cover.jpg');
      expect(entity.createdAt, now);
    });

    test('creates entity with null cover image path', () {
      final entity = NotebookEntity(
        id: 2,
        title: 'No Cover Notebook',
        coverImagePath: null,
        createdAt: now,
      );

      expect(entity.id, 2);
      expect(entity.coverImagePath, isNull);
    });

    test('two entities with same values are equal', () {
      final a = NotebookEntity(
        id: 1,
        title: 'Same',
        coverImagePath: null,
        createdAt: now,
      );
      final b = NotebookEntity(
        id: 1,
        title: 'Same',
        coverImagePath: null,
        createdAt: now,
      );

      expect(a, equals(b));
    });

    test('two entities with different ids are not equal', () {
      final a = NotebookEntity(
        id: 1,
        title: 'Same',
        coverImagePath: null,
        createdAt: now,
      );
      final b = NotebookEntity(
        id: 2,
        title: 'Same',
        coverImagePath: null,
        createdAt: now,
      );

      expect(a, isNot(equals(b)));
    });
  });

  group('SketchEntity', () {
    final now = DateTime(2026, 1, 1, 12, 0, 0);

    test('creates entity with all required fields', () {
      final entity = SketchEntity(
        id: 10,
        notebookId: 1,
        imagePath: '/sketches/page1.jpg',
        orderIndex: 0,
        createdAt: now,
      );

      expect(entity.id, 10);
      expect(entity.notebookId, 1);
      expect(entity.imagePath, '/sketches/page1.jpg');
      expect(entity.orderIndex, 0);
      expect(entity.createdAt, now);
    });

    test('creates entity with a different order index', () {
      final entity = SketchEntity(
        id: 11,
        notebookId: 1,
        imagePath: '/sketches/page2.jpg',
        orderIndex: 3,
        createdAt: now,
      );

      expect(entity.orderIndex, 3);
      expect(entity.imagePath, '/sketches/page2.jpg');
    });

    test('two entities with same values are equal', () {
      final a = SketchEntity(
        id: 10,
        notebookId: 1,
        imagePath: '/sketches/page1.jpg',
        orderIndex: 0,
        createdAt: now,
      );
      final b = SketchEntity(
        id: 10,
        notebookId: 1,
        imagePath: '/sketches/page1.jpg',
        orderIndex: 0,
        createdAt: now,
      );

      expect(a, equals(b));
    });

    test('two entities with different order indexes are not equal', () {
      final a = SketchEntity(
        id: 10,
        notebookId: 1,
        imagePath: '/sketches/page1.jpg',
        orderIndex: 0,
        createdAt: now,
      );
      final b = SketchEntity(
        id: 10,
        notebookId: 1,
        imagePath: '/sketches/page1.jpg',
        orderIndex: 5,
        createdAt: now,
      );

      expect(a, isNot(equals(b)));
    });
  });
}
