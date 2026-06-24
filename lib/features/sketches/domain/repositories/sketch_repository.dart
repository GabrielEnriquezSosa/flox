import '../entities/sketch_entity.dart';

abstract class SketchRepository {
  Stream<List<SketchEntity>> watchSketchesByNotebook(int notebookId);
  Future<void> addSketch(SketchEntity sketch, String sourceImagePath);
  Future<void> deleteSketch(int sketchId);
  Future<void> reorderSketches(int notebookId, List<int> sketchIdsInOrder);
}
