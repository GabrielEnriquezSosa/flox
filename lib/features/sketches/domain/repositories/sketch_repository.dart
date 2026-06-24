import '../entities/sketch_entity.dart';

abstract class SketchRepository {
  Stream<List<SketchEntity>> watchSketchesByNotebook(String notebookId);
  Future<void> addSketch(SketchEntity sketch, String sourceImagePath);
  Future<void> deleteSketch(String sketchId);
  Future<void> reorderSketches(String notebookId, List<String> sketchIdsInOrder);
}
