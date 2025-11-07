import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

// File storage for mobile/desktop platforms
class FileStorage {
  static Future<String> saveImageFile(dynamic imageFile, int itineraryItemId) async {
    // Cast to File for mobile/desktop
    final file = imageFile as File;
    // Check if the source file exists
    if (!await file.exists()) {
      throw Exception('Source image file does not exist: ${file.path}');
    }

    // Get app documents directory
    final appDir = await getApplicationDocumentsDirectory();
    final photosDir = Directory(path.join(appDir.path, 'stop_photos', '$itineraryItemId'));
    
    // Create directory if it doesn't exist
    if (!await photosDir.exists()) {
      await photosDir.create(recursive: true);
    }

    // Verify directory was created
    if (!await photosDir.exists()) {
      throw Exception('Failed to create photos directory: ${photosDir.path}');
    }

    // Generate unique filename
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final extension = path.extension(file.path);
    final filename = '${timestamp}$extension';
    final savedPath = path.join(photosDir.path, filename);

    // Copy the file
    final savedFile = await file.copy(savedPath);
    
    // Verify the file was copied
    if (!await savedFile.exists()) {
      throw Exception('File copy failed: $savedPath');
    }
    
    return savedFile.path;
  }
  
  static Future<void> deleteFile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      // Ignore file deletion errors
    }
  }
}

