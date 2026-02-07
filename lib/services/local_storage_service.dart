import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:uuid/uuid.dart';
import 'package:image/image.dart' as img;
import 'package:plant_watering_reminder/services/logger_service.dart';

class LocalStorageService {
  static const String imageDirectory = 'plant_images';
  final _uuid = const Uuid();
  final _logger = LoggerService();

  Future<String> get _localPath async {
    final directory = await getApplicationDocumentsDirectory();
    final imagesDir = Directory(path.join(directory.path, imageDirectory));
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }
    return imagesDir.path;
  }

  Future<String> saveImage(Uint8List imageData) async {
    final String fileName = '${_uuid.v4()}.jpg';
    final String localPath = await _localPath;
    final String filePath = path.join(localPath, fileName);

    // Compress image before saving
    final compressedImage = await compressImage(imageData);

    await File(filePath).writeAsBytes(compressedImage);
    return fileName;
  }

  Future<Uint8List?> getImage(String fileName) async {
    try {
      final String localPath = await _localPath;
      final String filePath = path.join(localPath, fileName);
      final File file = File(filePath);
      if (await file.exists()) {
        return await file.readAsBytes();
      }
      return null;
    } catch (e) {
      _logger.error('Error reading image', 'LocalStorageService', e);
      return null;
    }
  }

  Future<void> deleteImage(String fileName) async {
    try {
      final String localPath = await _localPath;
      final String filePath = path.join(localPath, fileName);
      final File file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      _logger.error('Error deleting image', 'LocalStorageService', e);
    }
  }

  Future<Uint8List> compressImage(
    Uint8List imageData, {
    int quality = 85,
    int maxWidth = 1024,
    int maxHeight = 1024,
  }) async {
    final img.Image? originalImage = img.decodeImage(imageData);
    if (originalImage == null) return imageData;

    // Calculate new dimensions maintaining aspect ratio
    double ratio = originalImage.width / originalImage.height;
    int width = originalImage.width;
    int height = originalImage.height;

    if (width > maxWidth) {
      width = maxWidth;
      height = (width / ratio).round();
    }

    if (height > maxHeight) {
      height = maxHeight;
      width = (height * ratio).round();
    }

    final img.Image resizedImage = img.copyResize(
      originalImage,
      width: width,
      height: height,
    );

    // Encode to JPEG with specified quality
    return Uint8List.fromList(img.encodeJpg(resizedImage, quality: quality));
  }
}
