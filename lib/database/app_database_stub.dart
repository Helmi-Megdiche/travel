// Stub file for web platform
// This file is never actually used on web, but prevents import errors
class AppDatabase {
  AppDatabase._();
  static final instance = AppDatabase._();
  Future<dynamic> get database async => throw UnimplementedError();
}

