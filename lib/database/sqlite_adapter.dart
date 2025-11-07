import 'idatabase.dart';
import '../models/place.dart';
import '../models/journal_entry.dart';
import '../models/day_plan.dart';
import '../models/itinerary_item.dart';
import '../models/favorite_place.dart';
import '../models/stop_photo.dart';
import 'app_database.dart';

// Adapter for SQLite database (only used on non-web platforms)
class SQLiteDatabaseAdapter implements IDatabase {
  final AppDatabase _db = AppDatabase.instance;

  @override
  Future<List<Place>> getAllPlaces() async {
    final db = await _db.database;
    final maps = await db.query('places');
    return maps.map((map) => Place.fromMap(map)).toList();
  }

  @override
  Future<int> insertPlace(Place place) async {
    final db = await _db.database;
    return await db.insert('places', place.toMap());
  }

  @override
  Future<int> updatePlace(Place place) async {
    final db = await _db.database;
    return await db.update('places', place.toMap(), where: 'id = ?', whereArgs: [place.id]);
  }

  @override
  Future<int> deletePlace(int id) async {
    final db = await _db.database;
    return await db.delete('places', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<List<Place>> getFavoritePlaces() async {
    final db = await _db.database;
    final maps = await db.query('places', where: 'isFavorite = ?', whereArgs: [1]);
    return maps.map((map) => Place.fromMap(map)).toList();
  }

  @override
  Future<List<JournalEntry>> getAllJournalEntries() async {
    final db = await _db.database;
    final maps = await db.query('journal_entries', orderBy: 'date DESC');
    return maps.map((map) => JournalEntry.fromMap(map)).toList();
  }

  @override
  Future<int> insertJournalEntry(JournalEntry entry) async {
    final db = await _db.database;
    return await db.insert('journal_entries', entry.toMap());
  }

  @override
  Future<int> updateJournalEntry(JournalEntry entry) async {
    final db = await _db.database;
    return await db.update('journal_entries', entry.toMap(), where: 'id = ?', whereArgs: [entry.id]);
  }

  @override
  Future<int> deleteJournalEntry(int id) async {
    final db = await _db.database;
    return await db.delete('journal_entries', where: 'id = ?', whereArgs: [id]);
  }

  // Day Plans operations
  @override
  Future<List<DayPlan>> getAllDayPlans() async {
    final db = await _db.database;
    final maps = await db.query('day_plans', orderBy: 'date DESC');
    return maps.map((map) => DayPlan.fromMap(map)).toList();
  }

  @override
  Future<int> insertDayPlan(DayPlan plan) async {
    final db = await _db.database;
    return await db.insert('day_plans', plan.toMap());
  }

  @override
  Future<int> updateDayPlan(DayPlan plan) async {
    final db = await _db.database;
    return await db.update('day_plans', plan.toMap(), where: 'id = ?', whereArgs: [plan.id]);
  }

  @override
  Future<int> deleteDayPlan(int id) async {
    final db = await _db.database;
    // Delete cascade will handle itinerary items
    return await db.delete('day_plans', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<DayPlan?> getDayPlanById(int id) async {
    final db = await _db.database;
    final maps = await db.query('day_plans', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return DayPlan.fromMap(maps.first);
  }

  // Itinerary Items operations
  @override
  Future<List<ItineraryItem>> getItineraryItemsByDayPlanId(int dayPlanId) async {
    final db = await _db.database;
    final maps = await db.query('itinerary_items', 
      where: 'dayPlanId = ?', 
      whereArgs: [dayPlanId],
      orderBy: 'time ASC'
    );
    return maps.map((map) => ItineraryItem.fromMap(map)).toList();
  }

  @override
  Future<int> insertItineraryItem(ItineraryItem item) async {
    final db = await _db.database;
    return await db.insert('itinerary_items', item.toMap());
  }

  @override
  Future<int> updateItineraryItem(ItineraryItem item) async {
    final db = await _db.database;
    return await db.update('itinerary_items', item.toMap(), where: 'id = ?', whereArgs: [item.id]);
  }

  @override
  Future<int> deleteItineraryItem(int id) async {
    final db = await _db.database;
    return await db.delete('itinerary_items', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<int> deleteItineraryItemsByDayPlanId(int dayPlanId) async {
    final db = await _db.database;
    return await db.delete('itinerary_items', where: 'dayPlanId = ?', whereArgs: [dayPlanId]);
  }

  // Favorite Places operations
  @override
  Future<List<FavoritePlace>> getAllFavoritePlaces() async {
    final db = await _db.database;
    final maps = await db.query('favorite_places', orderBy: 'createdAt DESC');
    return maps.map((map) => FavoritePlace.fromMap(map)).toList();
  }

  @override
  Future<int> insertFavoritePlace(FavoritePlace favorite) async {
    final db = await _db.database;
    return await db.insert('favorite_places', favorite.toMap());
  }

  @override
  Future<int> deleteFavoritePlace(int id) async {
    final db = await _db.database;
    return await db.delete('favorite_places', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<FavoritePlace?> getFavoritePlaceById(int id) async {
    final db = await _db.database;
    final maps = await db.query('favorite_places', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return FavoritePlace.fromMap(maps.first);
  }

  @override
  Future<FavoritePlace?> getFavoritePlaceByLocation(double latitude, double longitude) async {
    final db = await _db.database;
    // Find favorite within 50 meters (approximate)
    final maps = await db.query(
      'favorite_places',
      where: 'ABS(latitude - ?) < 0.0005 AND ABS(longitude - ?) < 0.0005',
      whereArgs: [latitude, longitude],
    );
    if (maps.isEmpty) return null;
    return FavoritePlace.fromMap(maps.first);
  }

  // Stop Photos operations
  @override
  Future<List<StopPhoto>> getStopPhotosByItineraryItemId(int itineraryItemId) async {
    final db = await _db.database;
    final maps = await db.query(
      'stop_photos',
      where: 'itineraryItemId = ?',
      whereArgs: [itineraryItemId],
      orderBy: 'createdAt DESC',
    );
    return maps.map((map) => StopPhoto.fromMap(map)).toList();
  }

  @override
  Future<int> insertStopPhoto(StopPhoto photo) async {
    final db = await _db.database;
    return await db.insert('stop_photos', photo.toMap());
  }

  @override
  Future<int> deleteStopPhoto(int id) async {
    final db = await _db.database;
    return await db.delete('stop_photos', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<int> deleteStopPhotosByItineraryItemId(int itineraryItemId) async {
    final db = await _db.database;
    return await db.delete('stop_photos', where: 'itineraryItemId = ?', whereArgs: [itineraryItemId]);
  }

  @override
  Future<StopPhoto?> getStopPhotoById(int id) async {
    final db = await _db.database;
    final maps = await db.query('stop_photos', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return StopPhoto.fromMap(maps.first);
  }
}

