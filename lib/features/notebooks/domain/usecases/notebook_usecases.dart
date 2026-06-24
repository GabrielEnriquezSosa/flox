import '../entities/notebook_entity.dart';
import '../repositories/notebook_repository.dart';

class GetAllNotebooksUseCase {
  final NotebookRepository _repository;
  GetAllNotebooksUseCase(this._repository);

  Stream<List<NotebookEntity>> call() => _repository.watchAllNotebooks();
}

class CreateNotebookUseCase {
  final NotebookRepository _repository;
  CreateNotebookUseCase(this._repository);

  Future<void> call(NotebookEntity notebook) => _repository.createNotebook(notebook);
}

class DeleteNotebookUseCase {
  final NotebookRepository _repository;
  DeleteNotebookUseCase(this._repository);

  Future<void> call(String id) => _repository.deleteNotebook(id);
}

class UpdateNotebookUseCase {
  final NotebookRepository _repository;
  UpdateNotebookUseCase(this._repository);

  Future<void> call(NotebookEntity notebook) => _repository.updateNotebook(notebook);
}
