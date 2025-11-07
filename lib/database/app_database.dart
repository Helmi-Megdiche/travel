import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class AppDatabase {
  static final AppDatabase instance = AppDatabase._init();
  static Database? _database;

  AppDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('travel_together.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 4, // Increment version for stop_photos table
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add day_plans and itinerary_items tables
      await db.execute('''
        CREATE TABLE day_plans (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT NOT NULL,
          date TEXT NOT NULL
        )
      ''');

      await db.execute('''
        CREATE TABLE itinerary_items (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          dayPlanId INTEGER NOT NULL,
          name TEXT NOT NULL,
          latitude REAL NOT NULL,
          longitude REAL NOT NULL,
          time TEXT NOT NULL,
          note TEXT,
          category TEXT,
          FOREIGN KEY (dayPlanId) REFERENCES day_plans(id) ON DELETE CASCADE
        )
      ''');
    }
    if (oldVersion < 3) {
      // Add favorite_places table
      await db.execute('''
        CREATE TABLE favorite_places (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          latitude REAL NOT NULL,
          longitude REAL NOT NULL,
          category TEXT,
          note TEXT,
          address TEXT,
          createdAt TEXT NOT NULL
        )
      ''');
    }
    if (oldVersion < 4) {
      // Add stop_photos table
      await db.execute('''
        CREATE TABLE stop_photos (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          itineraryItemId INTEGER NOT NULL,
          photoPath TEXT NOT NULL,
          createdAt TEXT NOT NULL,
          caption TEXT,
          FOREIGN KEY (itineraryItemId) REFERENCES itinerary_items(id) ON DELETE CASCADE
        )
      ''');
    }
  }

  Future<void> _createDB(Database db, int version) async {
    // Create places table
    await db.execute('''
      CREATE TABLE places (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        isFavorite INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // Create journal_entries table
    await db.execute('''
      CREATE TABLE journal_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        date TEXT NOT NULL,
        location TEXT NOT NULL,
        photoPath TEXT
      )
    ''');

    // Create day_plans table
    await db.execute('''
      CREATE TABLE day_plans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        date TEXT NOT NULL
      )
    ''');

    // Create itinerary_items table
    await db.execute('''
      CREATE TABLE itinerary_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        dayPlanId INTEGER NOT NULL,
        name TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        time TEXT NOT NULL,
        note TEXT,
        category TEXT,
        FOREIGN KEY (dayPlanId) REFERENCES day_plans(id) ON DELETE CASCADE
      )
    ''');

    // Create favorite_places table
    await db.execute('''
      CREATE TABLE favorite_places (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        category TEXT,
        note TEXT,
        address TEXT,
        createdAt TEXT NOT NULL
      )
    ''');

    // Create stop_photos table
    await db.execute('''
      CREATE TABLE stop_photos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        itineraryItemId INTEGER NOT NULL,
        photoPath TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        caption TEXT,
        FOREIGN KEY (itineraryItemId) REFERENCES itinerary_items(id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }
}

