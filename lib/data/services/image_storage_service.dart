import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Guarda copias locales permanentes de fotos de comidas para acceso offline.
class ImageStorageService {
  ImageStorageService({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;

  Future<String> persistMealImage(String sourcePath) async {
    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) {
      return sourcePath;
    }

    final docsDir = await getApplicationDocumentsDirectory();
    final mealsDir = Directory(p.join(docsDir.path, 'meal_photos'));
    if (!await mealsDir.exists()) {
      await mealsDir.create(recursive: true);
    }

    final ext = p.extension(sourcePath).isNotEmpty
        ? p.extension(sourcePath)
        : '.jpg';
    final targetPath = p.join(mealsDir.path, 'meal_${_uuid.v4()}$ext');
    final copied = await sourceFile.copy(targetPath);
    return copied.path;
  }
}
