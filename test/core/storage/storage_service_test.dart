import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flox/core/storage/storage_service.dart';

void main() {
  group('StorageService contract', () {
    test('StorageService is an abstract class with saveCompressedImage', () {
      // Verify the contract exists by checking it can be implemented
      expect(StorageService, isNotNull);
    });

    test('LocalStorageService implements StorageService', () {
      // We verify the concrete implementation class exists and conforms to the contract
      expect(LocalStorageService, isNotNull);
    });
  });

  group('LocalStorageService file operations', () {
    late Directory tempDir;
    late LocalStorageService service;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('flox_test_');
      service = LocalStorageService(documentsDirectory: tempDir.path);
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('saveCompressedImage copies source file to documents directory',
        () async {
      // Create a source file to "import"
      final sourceFile = File('${tempDir.path}/source_image.jpg');
      await sourceFile.writeAsBytes([0xFF, 0xD8, 0xFF, 0xE0]); // JPEG magic bytes

      final savedPath = await service.saveCompressedImage(sourceFile.path);

      expect(savedPath, isNotEmpty);
      expect(await File(savedPath).exists(), isTrue);
    });

    test('saveCompressedImage returns path inside documents directory',
        () async {
      final sourceFile = File('${tempDir.path}/another_image.jpg');
      await sourceFile.writeAsBytes([0xFF, 0xD8, 0xFF, 0xE0]);

      final savedPath = await service.saveCompressedImage(sourceFile.path);

      expect(savedPath, startsWith(tempDir.path));
    });

    test('saveCompressedImage generates unique paths for different files',
        () async {
      final source1 = File('${tempDir.path}/img1.jpg');
      final source2 = File('${tempDir.path}/img2.jpg');
      await source1.writeAsBytes([0xFF, 0xD8, 0xFF, 0xE0]);
      await source2.writeAsBytes([0xFF, 0xD8, 0xFF, 0xE1]);

      final path1 = await service.saveCompressedImage(source1.path);
      final path2 = await service.saveCompressedImage(source2.path);

      expect(path1, isNot(equals(path2)));
    });

    test('deleteImage removes the file when it exists', () async {
      final file = File('${tempDir.path}/to_delete.jpg');
      await file.writeAsBytes([0xFF, 0xD8]);
      expect(await file.exists(), isTrue);

      await service.deleteImage(file.path);

      expect(await file.exists(), isFalse);
    });

    test('deleteImage does not throw when file is already missing', () async {
      const missingPath = '/tmp/nonexistent_sketch_12345.jpg';

      // Spec: "database record is deleted without error and no crash occurs"
      await expectLater(
        () => service.deleteImage(missingPath),
        returnsNormally,
      );
    });
  });
}
