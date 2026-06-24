import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/repositories/notebook_repository_impl.dart';
import '../../domain/entities/notebook_entity.dart';
import '../../domain/repositories/notebook_repository.dart';
import '../../domain/usecases/notebook_usecases.dart';

final notebookRepositoryProvider = Provider<NotebookRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return NotebookRepositoryImpl(db.notebookDao);
});

final getAllNotebooksUseCaseProvider = Provider<GetAllNotebooksUseCase>((ref) {
  return GetAllNotebooksUseCase(ref.watch(notebookRepositoryProvider));
});

final createNotebookUseCaseProvider = Provider<CreateNotebookUseCase>((ref) {
  return CreateNotebookUseCase(ref.watch(notebookRepositoryProvider));
});

final deleteNotebookUseCaseProvider = Provider<DeleteNotebookUseCase>((ref) {
  return DeleteNotebookUseCase(ref.watch(notebookRepositoryProvider));
});

final updateNotebookUseCaseProvider = Provider<UpdateNotebookUseCase>((ref) {
  return UpdateNotebookUseCase(ref.watch(notebookRepositoryProvider));
});

final notebooksProvider = AsyncNotifierProvider<NotebooksNotifier, List<NotebookEntity>>(
  NotebooksNotifier.new,
);

class NotebooksNotifier extends AsyncNotifier<List<NotebookEntity>> {
  StreamSubscription<List<NotebookEntity>>? _subscription;

  @override
  FutureOr<List<NotebookEntity>> build() {
    final useCase = ref.watch(getAllNotebooksUseCaseProvider);
    
    _subscription?.cancel();
    _subscription = useCase().listen((notebooks) {
      state = AsyncData(notebooks);
    });
    
    ref.onDispose(() {
      _subscription?.cancel();
    });

    return [];
  }

  Future<void> createNotebook(NotebookEntity notebook) async {
    final useCase = ref.read(createNotebookUseCaseProvider);
    await useCase(notebook);
  }

  Future<void> deleteNotebook(String id) async {
    final useCase = ref.read(deleteNotebookUseCaseProvider);
    await useCase(id);
  }

  Future<void> updateNotebook(NotebookEntity notebook) async {
    final useCase = ref.read(updateNotebookUseCaseProvider);
    await useCase(notebook);
  }
}
