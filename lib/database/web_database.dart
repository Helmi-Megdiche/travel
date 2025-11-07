import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/place.dart';
import '../models/journal_entry.dart';
import '../models/day_plan.dart';
import '../models/itinerary_item.dart';
import '../models/favorite_place.dart';
import '../models/stop_photo.dart';
import 'idatabase.dart';

// Web-compatible database using SharedPreferences
class WebDatabase implements IDatabase {
  static final WebDatabase instance = WebDatabase._init();
  SharedPreferences? _prefs;

  WebDatabase._init();

  Future<SharedPreferences> get prefs async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  // Places operations
  @override
  Future<List<Place>> getAllPlaces() async {
    final prefs = await this.prefs;
    final placesJson = prefs.getStringList('places') ?? [];
    return placesJson
        .map((json) => Place.fromMap(jsonDecode(json)))
        .toList();
  }

  @override
  Future<int> insertPlace(Place place) async {
    final places = await getAllPlaces();
    final newId = places.isEmpty ? 1 : (places.map((p) => p.id ?? 0).reduce((a, b) => a > b ? a : b) + 1);
    final newPlace = place.copyWith(id: newId);
    places.add(newPlace);
    await _savePlaces(places);
    return newId;
  }

  @override
  Future<int> updatePlace(Place place) async {
    final places = await getAllPlaces();
    final index = places.indexWhere((p) => p.id == place.id);
    if (index != -1) {
      places[index] = place;
      await _savePlaces(places);
      return 1;
    }
    return 0;
  }

  @override
  Future<int> deletePlace(int id) async {
    final places = await getAllPlaces();
    places.removeWhere((p) => p.id == id);
    await _savePlaces(places);
    return 1;
  }

  @override
  Future<List<Place>> getFavoritePlaces() async {
    final places = await getAllPlaces();
    return places.where((p) => p.isFavorite).toList();
  }

  Future<void> _savePlaces(List<Place> places) async {
    final prefs = await this.prefs;
    final placesJson = places.map((p) => jsonEncode(p.toMap())).toList();
    await prefs.setStringList('places', placesJson);
  }

  // Journal entries operations
  @override
  Future<List<JournalEntry>> getAllJournalEntries() async {
    final prefs = await this.prefs;
    final entriesJson = prefs.getStringList('journal_entries') ?? [];
    final entries = entriesJson
        .map((json) => JournalEntry.fromMap(jsonDecode(json)))
        .toList();
    entries.sort((a, b) => b.date.compareTo(a.date));
    return entries;
  }

  @override
  Future<int> insertJournalEntry(JournalEntry entry) async {
    final entries = await getAllJournalEntries();
    final newId = entries.isEmpty ? 1 : (entries.map((e) => e.id ?? 0).reduce((a, b) => a > b ? a : b) + 1);
    final newEntry = entry.copyWith(id: newId);
    entries.add(newEntry);
    await _saveJournalEntries(entries);
    return newId;
  }

  @override
  Future<int> updateJournalEntry(JournalEntry entry) async {
    final entries = await getAllJournalEntries();
    final index = entries.indexWhere((e) => e.id == entry.id);
    if (index != -1) {
      entries[index] = entry;
      await _saveJournalEntries(entries);
      return 1;
    }
    return 0;
  }

  @override
  Future<int> deleteJournalEntry(int id) async {
    final entries = await getAllJournalEntries();
    entries.removeWhere((e) => e.id == id);
    await _saveJournalEntries(entries);
    return 1;
  }

  Future<void> _saveJournalEntries(List<JournalEntry> entries) async {
    final prefs = await this.prefs;
    final entriesJson = entries.map((e) => jsonEncode(e.toMap())).toList();
    await prefs.setStringList('journal_entries', entriesJson);
  }

  // Day Plans operations
  @override
  Future<List<DayPlan>> getAllDayPlans() async {
    final prefs = await this.prefs;
    final plansJson = prefs.getStringList('day_plans') ?? [];
    final plans = plansJson
        .map((json) => DayPlan.fromMap(jsonDecode(json)))
        .toList();
    plans.sort((a, b) => b.date.compareTo(a.date));
    return plans;
  }

  @override
  Future<int> insertDayPlan(DayPlan plan) async {
    final plans = await getAllDayPlans();
    final newId = plans.isEmpty ? 1 : (plans.map((p) => p.id ?? 0).reduce((a, b) => a > b ? a : b) + 1);
    final newPlan = plan.copyWith(id: newId);
    plans.add(newPlan);
    await _saveDayPlans(plans);
    return newId;
  }

  @override
  Future<int> updateDayPlan(DayPlan plan) async {
    final plans = await getAllDayPlans();
    final index = plans.indexWhere((p) => p.id == plan.id);
    if (index != -1) {
      plans[index] = plan;
      await _saveDayPlans(plans);
      return 1;
    }
    return 0;
  }

  @override
  Future<int> deleteDayPlan(int id) async {
    final plans = await getAllDayPlans();
    plans.removeWhere((p) => p.id == id);
    await _saveDayPlans(plans);
    // Also delete all itinerary items for this plan
    await deleteItineraryItemsByDayPlanId(id);
    return 1;
  }

  @override
  Future<DayPlan?> getDayPlanById(int id) async {
    final plans = await getAllDayPlans();
    try {
      return plans.firstWhere((p) => p.id == id);
    } catch (e) {
      return null;
    }
  }

  Future<void> _saveDayPlans(List<DayPlan> plans) async {
    final prefs = await this.prefs;
    final plansJson = plans.map((p) => jsonEncode(p.toMap())).toList();
    await prefs.setStringList('day_plans', plansJson);
  }

  // Itinerary Items operations
  @override
  Future<List<ItineraryItem>> getItineraryItemsByDayPlanId(int dayPlanId) async {
    final prefs = await this.prefs;
    final itemsJson = prefs.getStringList('itinerary_items') ?? [];
    final items = itemsJson
        .map((json) => ItineraryItem.fromMap(jsonDecode(json)))
        .where((item) => item.dayPlanId == dayPlanId)
        .toList();
    items.sort((a, b) => a.time.compareTo(b.time));
    return items;
  }

  @override
  Future<int> insertItineraryItem(ItineraryItem item) async {
    final items = await _getAllItineraryItems();
    final newId = items.isEmpty ? 1 : (items.map((i) => i.id ?? 0).reduce((a, b) => a > b ? a : b) + 1);
    final newItem = item.copyWith(id: newId);
    items.add(newItem);
    await _saveItineraryItems(items);
    return newId;
  }

  @override
  Future<int> updateItineraryItem(ItineraryItem item) async {
    final items = await _getAllItineraryItems();
    final index = items.indexWhere((i) => i.id == item.id);
    if (index != -1) {
      items[index] = item;
      await _saveItineraryItems(items);
      return 1;
    }
    return 0;
  }

  @override
  Future<int> deleteItineraryItem(int id) async {
    final items = await _getAllItineraryItems();
    items.removeWhere((i) => i.id == id);
    await _saveItineraryItems(items);
    return 1;
  }

  @override
  Future<int> deleteItineraryItemsByDayPlanId(int dayPlanId) async {
    final items = await _getAllItineraryItems();
    items.removeWhere((i) => i.dayPlanId == dayPlanId);
    await _saveItineraryItems(items);
    return 1;
  }

  Future<List<ItineraryItem>> _getAllItineraryItems() async {
    final prefs = await this.prefs;
    final itemsJson = prefs.getStringList('itinerary_items') ?? [];
    return itemsJson
        .map((json) => ItineraryItem.fromMap(jsonDecode(json)))
        .toList();
  }

  Future<void> _saveItineraryItems(List<ItineraryItem> items) async {
    final prefs = await this.prefs;
    final itemsJson = items.map((i) => jsonEncode(i.toMap())).toList();
    await prefs.setStringList('itinerary_items', itemsJson);
  }

  // Favorite Places operations
  @override
  Future<List<FavoritePlace>> getAllFavoritePlaces() async {
    final prefs = await this.prefs;
    final favoritesJson = prefs.getStringList('favorite_places') ?? [];
    final favorites = favoritesJson
        .map((json) => FavoritePlace.fromMap(jsonDecode(json)))
        .toList();
    favorites.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return favorites;
  }

  @override
  Future<int> insertFavoritePlace(FavoritePlace favorite) async {
    final favorites = await getAllFavoritePlaces();
    final newId = favorites.isEmpty ? 1 : (favorites.map((f) => f.id ?? 0).reduce((a, b) => a > b ? a : b) + 1);
    final newFavorite = favorite.copyWith(id: newId);
    favorites.add(newFavorite);
    await _saveFavoritePlaces(favorites);
    return newId;
  }

  @override
  Future<int> deleteFavoritePlace(int id) async {
    final favorites = await getAllFavoritePlaces();
    favorites.removeWhere((f) => f.id == id);
    await _saveFavoritePlaces(favorites);
    return 1;
  }

  @override
  Future<FavoritePlace?> getFavoritePlaceById(int id) async {
    final favorites = await getAllFavoritePlaces();
    try {
      return favorites.firstWhere((f) => f.id == id);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<FavoritePlace?> getFavoritePlaceByLocation(double latitude, double longitude) async {
    final favorites = await getAllFavoritePlaces();
    // Find favorite within 50 meters (approximate)
    try {
      return favorites.firstWhere((f) =>
          (f.latitude - latitude).abs() < 0.0005 &&
          (f.longitude - longitude).abs() < 0.0005);
    } catch (e) {
      return null;
    }
  }

  Future<void> _saveFavoritePlaces(List<FavoritePlace> favorites) async {
    final prefs = await this.prefs;
    final favoritesJson = favorites.map((f) => jsonEncode(f.toMap())).toList();
    await prefs.setStringList('favorite_places', favoritesJson);
  }

  // Stop Photos operations
  @override
  Future<List<StopPhoto>> getStopPhotosByItineraryItemId(int itineraryItemId) async {
    final prefs = await this.prefs;
    final photosJson = prefs.getStringList('stop_photos') ?? [];
    final photos = photosJson
        .map((json) => StopPhoto.fromMap(jsonDecode(json)))
        .where((photo) => photo.itineraryItemId == itineraryItemId)
        .toList();
    photos.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return photos;
  }

  @override
  Future<int> insertStopPhoto(StopPhoto photo) async {
    final photos = await _getAllStopPhotos();
    final newId = photos.isEmpty ? 1 : (photos.map((p) => p.id ?? 0).reduce((a, b) => a > b ? a : b) + 1);
    final newPhoto = photo.copyWith(id: newId);
    photos.add(newPhoto);
    await _saveStopPhotos(photos);
    return newId;
  }

  @override
  Future<int> deleteStopPhoto(int id) async {
    final photos = await _getAllStopPhotos();
    photos.removeWhere((p) => p.id == id);
    await _saveStopPhotos(photos);
    return 1;
  }

  @override
  Future<int> deleteStopPhotosByItineraryItemId(int itineraryItemId) async {
    final photos = await _getAllStopPhotos();
    photos.removeWhere((p) => p.itineraryItemId == itineraryItemId);
    await _saveStopPhotos(photos);
    return 1;
  }

  @override
  Future<StopPhoto?> getStopPhotoById(int id) async {
    final photos = await _getAllStopPhotos();
    try {
      return photos.firstWhere((p) => p.id == id);
    } catch (e) {
      return null;
    }
  }

  Future<List<StopPhoto>> _getAllStopPhotos() async {
    final prefs = await this.prefs;
    final photosJson = prefs.getStringList('stop_photos') ?? [];
    return photosJson
        .map((json) => StopPhoto.fromMap(jsonDecode(json)))
        .toList();
  }

  Future<void> _saveStopPhotos(List<StopPhoto> photos) async {
    final prefs = await this.prefs;
    final photosJson = photos.map((p) => jsonEncode(p.toMap())).toList();
    await prefs.setStringList('stop_photos', photosJson);
  }
}

