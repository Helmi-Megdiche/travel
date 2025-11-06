import '../database/database_factory.dart';
import '../models/place.dart';

class PlaceService {
  final _database = DatabaseFactory.getDatabase();

  Future<int> insert(Place place) async {
    return await _database.insertPlace(place);
  }

  Future<List<Place>> getAll() async {
    return await _database.getAllPlaces();
  }

  Future<Place?> getById(int id) async {
    final places = await getAll();
    try {
      return places.firstWhere((p) => p.id == id);
    } catch (e) {
      return null;
    }
  }

  Future<int> update(Place place) async {
    return await _database.updatePlace(place);
  }

  Future<int> delete(int id) async {
    return await _database.deletePlace(id);
  }

  Future<List<Place>> getFavorites() async {
    return await _database.getFavoritePlaces();
  }
}

