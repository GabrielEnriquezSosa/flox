import '../entities/notebook_entity.dart';

abstract class NotebookRepository {
  Stream<List<NotebookEntity>> watchAllNotebooks();
  Future<NotebookEntity> getNotebookById(String id);
  Future<void> createNotebook(NotebookEntity notebook);
  Future<void> deleteNotebook(String id);
  Future<void> updateNotebook(NotebookEntity notebook);
}
