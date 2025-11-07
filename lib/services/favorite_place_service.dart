import '../database/database_factory.dart';
import '../models/favorite_place.dart';

class FavoritePlaceService {
  final _database = DatabaseFactory.getDatabase();

  Future<List<FavoritePlace>> getAllFavoritePlaces() async {
    return await _database.getAllFavoritePlaces();
  }

  Future<FavoritePlace?> getFavoritePlaceById(int id) async {
    return await _database.getFavoritePlaceById(id);
  }

  Future<FavoritePlace?> getFavoritePlaceByLocation(double latitude, double longitude) async {
    return await _database.getFavoritePlaceByLocation(latitude, longitude);
  }

  Future<int> insertFavoritePlace(FavoritePlace favorite) async {
    return await _database.insertFavoritePlace(favorite);
  }

  Future<int> deleteFavoritePlace(int id) async {
    return await _database.deleteFavoritePlace(id);
  }

  /// Check if a place at the given location is already favorited
  Future<bool> isPlaceFavorited(double latitude, double longitude) async {
    final favorite = await getFavoritePlaceByLocation(latitude, longitude);
    return favorite != null;
  }

  /// Toggle favorite status for a place
  /// Returns true if favorited, false if unfavorited
  Future<bool> toggleFavorite({
    required String name,
    required double latitude,
    required double longitude,
    String? category,
    String? note,
    String? address,
  }) async {
    final existing = await getFavoritePlaceByLocation(latitude, longitude);
    
    if (existing != null) {
      // Unfavorite
      await deleteFavoritePlace(existing.id!);
      return false;
    } else {
      // Favorite
      final favorite = FavoritePlace(
        name: name,
        latitude: latitude,
        longitude: longitude,
        category: category,
        note: note,
        address: address,
      );
      await insertFavoritePlace(favorite);
      return true;
    }
  }
}

