import '../../../../core/database/database.dart';
import '../../../../core/database/notebook_dao.dart';
import '../../domain/entities/notebook_entity.dart';
import '../../domain/repositories/notebook_repository.dart';

class NotebookRepositoryImpl implements NotebookRepository {
  final NotebookDao _dao;

  NotebookRepositoryImpl(this._dao);

  @override
  Stream<List<NotebookEntity>> watchAllNotebooks() {
    return _dao.watchAllNotebooks().map((records) => records
        .map((r) => NotebookEntity(
              id: r.id,
              title: r.title,
              coverImagePath: r.coverImagePath,
              createdAt: r.createdAt,
            ))
        .toList());
  }

  @override
  Future<NotebookEntity> getNotebookById(int id) async {
    final record = await _dao.getNotebookById(id);
    if (record == null) throw Exception('Notebook not found');
    return NotebookEntity(
      id: record.id,
      title: record.title,
      coverImagePath: record.coverImagePath,
      createdAt: record.createdAt,
    );
  }

  @override
  Future<void> createNotebook(NotebookEntity notebook) async {
    await _dao.insertNotebook(NotebooksCompanion.insert(
      title: notebook.title,
      coverImagePath: Value(notebook.coverImagePath),
      createdAt: Value(notebook.createdAt),
    ));
  }

  @override
  Future<void> deleteNotebook(int id) async {
    await _dao.deleteNotebook(id);
  }

  @override
  Future<void> updateNotebook(NotebookEntity notebook) async {
    await _dao.updateNotebook(NotebooksCompanion(
      id: Value(notebook.id),
      title: Value(notebook.title),
      coverImagePath: Value(notebook.coverImagePath),
      createdAt: Value(notebook.createdAt),
    ));
  }
}
