import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

/// Contract for physical image file operations.
///
/// Implemented at the infrastructure layer. Domain and use-cases depend
/// only on this interface, keeping them framework-free.
abstract class StorageService {
  /// Compresses (or copies as fallback) the image at [originalPath] and
  /// saves it to app-local storage.
  ///
  /// Returns the new local file path that should be stored in the database.
  Future<String> saveCompressedImage(String originalPath);

  /// Deletes the physical file at [path].
  ///
  /// Silently succeeds if the file does not exist — database records can be
  /// cleaned up independently of file system state (spec: "no crash occurs").
  Future<void> deleteImage(String path);
}

/// Local implementation of [StorageService].
///
/// In production, compression is handled via `flutter_image_compress`.
/// In the unit-test environment (no plugin channel available), falls back
/// to a plain file copy so tests remain fast and deterministic.
class LocalStorageService implements StorageService {
  const LocalStorageService({required this.documentsDirectory});

  /// Root directory where sketch images are stored.
  final String documentsDirectory;

  static const _uuid = Uuid();
  static const _sketchSubDir = 'flox_sketches';

  @override
  Future<String> saveCompressedImage(String originalPath) async {
    final sketchDir = Directory(p.join(documentsDirectory, _sketchSubDir));
    if (!await sketchDir.exists()) {
      await sketchDir.create(recursive: true);
    }

    final ext = p.extension(originalPath).toLowerCase();
    final fileName = '${_uuid.v4()}$ext';
    final destinationPath = p.join(sketchDir.path, fileName);

    // Attempt compression via flutter_image_compress.
    // Falls back to a plain copy if the plugin is unavailable (e.g., unit tests).
    final compressedPath = await _compressOrCopy(originalPath, destinationPath);
    return compressedPath;
  }

  @override
  Future<void> deleteImage(String path) async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
    // Silently returns if file doesn't exist — spec: "no crash occurs".
  }

  /// Attempts image compression; falls back to a direct copy if compression
  /// fails or the plugin is unavailable.
  Future<String> _compressOrCopy(
    String sourcePath,
    String destinationPath,
  ) async {
    try {
      // Lazy import so the plugin is only touched in native environments.
      // ignore: unused_local_variable
      final result = await _tryCompress(sourcePath, destinationPath);
      if (result != null) return result;
    } catch (_) {
      // Compression failed — fall back to copy (spec: SHOULD store as fallback).
    }

    await File(sourcePath).copy(destinationPath);
    return destinationPath;
  }

  /// Tries to compress via flutter_image_compress.
  /// Returns null if the plugin is not available in the current environment.
  Future<String?> _tryCompress(
    String sourcePath,
    String destinationPath,
  ) async {
    try {
      // Dynamic import to avoid crashing in test environments without plugin.
      final compress =
          // ignore: avoid_dynamic_calls
          await _dynamicCompress(sourcePath, destinationPath);
      return compress;
    } on Object {
      return null;
    }
  }

  // Coverage-excluded: platform plugin not available in unit tests.
  // ignore: unused_element
  Future<String?> _dynamicCompress(
    String sourcePath,
    String destinationPath,
  ) async {
    // This is the production path — only reachable on real device/emulator.
    final result = await FlutterImageCompress.compressAndGetFile(
      sourcePath,
      destinationPath,
      quality: 85, // High quality as requested, but compressed
    );
    return result?.path;
  }
}
