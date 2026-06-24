import '../../../core/database/database.dart';
import '../../../core/database/sketch_dao.dart';
import '../../../core/storage/storage_service.dart';
import '../domain/entities/sketch_entity.dart';
import '../domain/repositories/sketch_repository.dart';

class SketchRepositoryImpl implements SketchRepository {
  final SketchDao _dao;
  final StorageService _storageService;

  SketchRepositoryImpl(this._dao, this._storageService);

  @override
  Stream<List<SketchEntity>> watchSketchesByNotebook(String notebookId) {
    return _dao.watchSketchesInNotebook(notebookId).map((records) => records
        .map((r) => SketchEntity(
              id: r.id,
              notebookId: r.notebookId,
              imagePath: r.imagePath,
              orderIndex: r.orderIndex,
              createdAt: r.createdAt,
            ))
        .toList());
  }

  @override
  Future<void> addSketch(SketchEntity sketch, String sourceImagePath) async {
    // 1. Guardar la imagen físicamente (con compresión en el futuro)
    final savedPath = await _storageService.saveImage(sourceImagePath, sketch.id);
    
    // 2. Insertar en la BD
    await _dao.insertSketch(SketchesCompanion.insert(
      id: sketch.id,
      notebookId: sketch.notebookId,
      imagePath: savedPath,
      orderIndex: sketch.orderIndex,
      createdAt: sketch.createdAt,
    ));
  }

  @override
  Future<void> deleteSketch(String sketchId) async {
    // Obtener info antes de borrar para saber el path
    final record = await _dao.getSketchById(sketchId);
    if (record != null) {
      await _dao.deleteSketch(sketchId);
      await _storageService.deleteImage(record.imagePath);
    }
  }

  @override
  Future<void> reorderSketches(String notebookId, List<String> sketchIdsInOrder) async {
    await _dao.updateSketchOrder(sketchIdsInOrder);
  }
}
