import 'package:flutter/foundation.dart' show kIsWeb;
import 'file_storage.dart' if (dart.library.html) 'file_storage_stub.dart';
import '../database/database_factory.dart';
import '../models/stop_photo.dart';

class StopPhotoService {
  final _database = DatabaseFactory.getDatabase();

  Future<List<StopPhoto>> getPhotosByStopId(int itineraryItemId) async {
    return await _database.getStopPhotosByItineraryItemId(itineraryItemId);
  }

  Future<int> insertPhoto(StopPhoto photo) async {
    return await _database.insertStopPhoto(photo);
  }

  Future<int> deletePhoto(int id) async {
    final photo = await _database.getStopPhotoById(id);
    if (photo != null && !kIsWeb) {
      // Delete the actual file (only on mobile/desktop, not web)
      await FileStorage.deleteFile(photo.photoPath);
    }
    return await _database.deleteStopPhoto(id);
  }

  Future<int> deletePhotosByStopId(int itineraryItemId) async {
    final photos = await getPhotosByStopId(itineraryItemId);
    // Delete all photo files (only on mobile/desktop, not web)
    if (!kIsWeb) {
      for (final photo in photos) {
        await FileStorage.deleteFile(photo.photoPath);
      }
    }
    return await _database.deleteStopPhotosByItineraryItemId(itineraryItemId);
  }

  /// Save an image file to app storage and return the path
  Future<String> saveImageFile(dynamic imageFile, int itineraryItemId) async {
    try {
      if (kIsWeb) {
        // On web, just return the path as-is since file operations work differently
        if (imageFile is String) {
          return await FileStorage.saveImageFile(imageFile, itineraryItemId);
        }
        throw Exception('Web platform: Invalid image file type');
      }

      // For mobile/desktop platforms, imageFile should be a File
      return await FileStorage.saveImageFile(imageFile, itineraryItemId);
    } catch (e) {
      // Provide more detailed error information
      throw Exception('Failed to save image: ${e.toString()}');
    }
  }
}

