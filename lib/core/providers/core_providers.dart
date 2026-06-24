import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../database/database.dart';
import '../storage/storage_service.dart';

// Provider for the Database
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

// We need an async provider to get the application documents directory
final storageDirectoryProvider = FutureProvider<String>((ref) async {
  final directory = await getApplicationDocumentsDirectory();
  return directory.path;
});

// Provider for the StorageService
final storageServiceProvider = FutureProvider<StorageService>((ref) async {
  final directory = await ref.watch(storageDirectoryProvider.future);
  return LocalStorageService(documentsDirectory: directory);
});
