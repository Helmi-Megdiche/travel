import 'file_helper_io.dart' if (dart.library.html) 'file_helper_web.dart';

// Helper to create File objects
class FileHelper {
  static dynamic createFile(String path) {
    return FileHelperImpl.createFile(path);
  }
}

