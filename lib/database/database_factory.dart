import 'package:flutter/foundation.dart' show kIsWeb;
import 'idatabase.dart';
import 'web_database.dart' if (dart.library.io) 'web_database_stub.dart';
import 'sqlite_adapter_stub.dart' if (dart.library.io) 'sqlite_adapter.dart' as sqlite;

// Factory to get the right database implementation
class DatabaseFactory {
  static IDatabase getDatabase() {
    if (kIsWeb) {
      return WebDatabase.instance;
    } else {
      return sqlite.SQLiteDatabaseAdapter();
    }
  }
}

