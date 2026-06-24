import '../../../../core/database/database.dart';
import '../../../../core/database/sketch_dao.dart';
import '../../../../core/storage/storage_service.dart';
import '../../domain/entities/sketch_entity.dart';
import '../../domain/repositories/sketch_repository.dart';

class SketchRepositoryImpl implements SketchRepository {
  final SketchDao _dao;
  final StorageService _storageService;

  SketchRepositoryImpl(this._dao, this._storageService);

  @override
  Stream<List<SketchEntity>> watchSketchesByNotebook(int notebookId) {
    return _dao
        .watchSketchesForNotebook(notebookId)
        .map(
          (records) => records
              .map(
                (r) => SketchEntity(
                  id: r.id,
                  notebookId: r.notebookId,
                  imagePath: r.imagePath,
                  orderIndex: r.orderIndex,
                  createdAt: r.createdAt,
                ),
              )
              .toList(),
        );
  }

  @override
  Future<void> addSketch(SketchEntity sketch, String sourceImagePath) async {
    // 1. Guardar la imagen físicamente con compresión
    final savedPath = await _storageService.saveCompressedImage(
      sourceImagePath,
    );

    // 2. Insertar en la BD
    await _dao.insertSketch(
      SketchesCompanion.insert(
        notebookId: sketch.notebookId,
        imagePath: savedPath,
        orderIndex: sketch.orderIndex,
        createdAt: Value(sketch.createdAt),
      ),
    );
  }

  @override
  Future<void> deleteSketch(int sketchId) async {
    final record = await _dao.getSketchById(sketchId);
    if (record != null) {
      await _dao.deleteSketch(sketchId);
      await _storageService.deleteImage(record.imagePath);
    }
  }

  @override
  Future<void> reorderSketches(
    int notebookId,
    List<int> sketchIdsInOrder,
  ) async {
    for (int i = 0; i < sketchIdsInOrder.length; i++) {
      await _dao.updateSketchOrder(sketchIdsInOrder[i], i);
    }
  }
}
