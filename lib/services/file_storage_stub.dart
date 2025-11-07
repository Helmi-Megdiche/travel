// Stub for web platform - file operations not available
class FileStorage {
  static Future<String> saveImageFile(dynamic imageFile, int itineraryItemId) async {
    // On web, just return the path as-is
    if (imageFile is String) {
      return imageFile;
    }
    throw Exception('Web platform: Expected String path, got ${imageFile.runtimeType}');
  }
  
  static Future<void> deleteFile(String path) async {
    // On web, file deletion is handled by the browser
  }
}

