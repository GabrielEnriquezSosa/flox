import '../entities/notebook_entity.dart';

abstract class NotebookRepository {
  Stream<List<NotebookEntity>> watchAllNotebooks();
  Future<NotebookEntity> getNotebookById(int id);
  Future<void> createNotebook(NotebookEntity notebook);
  Future<void> deleteNotebook(int id);
  Future<void> updateNotebook(NotebookEntity notebook);
}
