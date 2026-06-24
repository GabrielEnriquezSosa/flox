import '../entities/sketch_entity.dart';
import '../repositories/sketch_repository.dart';

class WatchSketchesByNotebookUseCase {
  final SketchRepository _repository;
  WatchSketchesByNotebookUseCase(this._repository);

  Stream<List<SketchEntity>> call(int notebookId) => _repository.watchSketchesByNotebook(notebookId);
}

class AddSketchUseCase {
  final SketchRepository _repository;
  AddSketchUseCase(this._repository);

  Future<void> call(SketchEntity sketch, String sourceImagePath) => 
      _repository.addSketch(sketch, sourceImagePath);
}

class DeleteSketchUseCase {
  final SketchRepository _repository;
  DeleteSketchUseCase(this._repository);

  Future<void> call(int id) => _repository.deleteSketch(id);
}

class ReorderSketchesUseCase {
  final SketchRepository _repository;
  ReorderSketchesUseCase(this._repository);

  Future<void> call(int notebookId, List<int> sketchIdsInOrder) => 
      _repository.reorderSketches(notebookId, sketchIdsInOrder);
}
