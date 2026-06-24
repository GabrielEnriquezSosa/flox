import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/repositories/sketch_repository_impl.dart';
import '../../domain/entities/sketch_entity.dart';
import '../../domain/repositories/sketch_repository.dart';
import '../../domain/usecases/sketch_usecases.dart';

final sketchRepositoryProvider = FutureProvider<SketchRepository>((ref) async {
  final db = ref.watch(databaseProvider);
  final storageService = await ref.watch(storageServiceProvider.future);
  return SketchRepositoryImpl(db.sketchDao, storageService);
});

final watchSketchesUseCaseProvider = FutureProvider<WatchSketchesByNotebookUseCase>((ref) async {
  final repo = await ref.watch(sketchRepositoryProvider.future);
  return WatchSketchesByNotebookUseCase(repo);
});

final addSketchUseCaseProvider = FutureProvider<AddSketchUseCase>((ref) async {
  final repo = await ref.watch(sketchRepositoryProvider.future);
  return AddSketchUseCase(repo);
});

final deleteSketchUseCaseProvider = FutureProvider<DeleteSketchUseCase>((ref) async {
  final repo = await ref.watch(sketchRepositoryProvider.future);
  return DeleteSketchUseCase(repo);
});

final reorderSketchesUseCaseProvider = FutureProvider<ReorderSketchesUseCase>((ref) async {
  final repo = await ref.watch(sketchRepositoryProvider.future);
  return ReorderSketchesUseCase(repo);
});

// We use a family to provide state per notebook
final sketchesProvider = AsyncNotifierProviderFamily<SketchesNotifier, List<SketchEntity>, String>(
  SketchesNotifier.new,
);

class SketchesNotifier extends FamilyAsyncNotifier<List<SketchEntity>, String> {
  StreamSubscription<List<SketchEntity>>? _subscription;

  @override
  FutureOr<List<SketchEntity>> build(String arg) async {
    final watchUseCase = await ref.watch(watchSketchesUseCaseProvider.future);
    
    _subscription?.cancel();
    _subscription = watchUseCase(arg).listen((sketches) {
      state = AsyncData(sketches);
    });
    
    ref.onDispose(() {
      _subscription?.cancel();
    });

    return [];
  }

  Future<void> addSketch(SketchEntity sketch, String sourceImagePath) async {
    final useCase = await ref.read(addSketchUseCaseProvider.future);
    await useCase(sketch, sourceImagePath);
  }

  Future<void> deleteSketch(String id) async {
    final useCase = await ref.read(deleteSketchUseCaseProvider.future);
    await useCase(id);
  }

  Future<void> reorderSketches(List<String> sketchIdsInOrder) async {
    final useCase = await ref.read(reorderSketchesUseCaseProvider.future);
    // arg is the notebookId provided to the family
    await useCase(arg, sketchIdsInOrder);
  }
}
