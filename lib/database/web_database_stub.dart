// Stub file for non-web platforms
import 'idatabase.dart';
import '../models/place.dart';
import '../models/journal_entry.dart';
import '../models/day_plan.dart';
import '../models/itinerary_item.dart';
import '../models/favorite_place.dart';
import '../models/stop_photo.dart';

class WebDatabase implements IDatabase {
  WebDatabase._();
  static final instance = WebDatabase._();

  @override
  Future<List<Place>> getAllPlaces() async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<int> insertPlace(Place place) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<int> updatePlace(Place place) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<int> deletePlace(int id) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<List<Place>> getFavoritePlaces() async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<List<JournalEntry>> getAllJournalEntries() async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<int> insertJournalEntry(JournalEntry entry) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<int> updateJournalEntry(JournalEntry entry) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<int> deleteJournalEntry(int id) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<List<DayPlan>> getAllDayPlans() async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<int> insertDayPlan(DayPlan plan) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<int> updateDayPlan(DayPlan plan) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<int> deleteDayPlan(int id) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<DayPlan?> getDayPlanById(int id) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<List<ItineraryItem>> getItineraryItemsByDayPlanId(int dayPlanId) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<int> insertItineraryItem(ItineraryItem item) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<int> updateItineraryItem(ItineraryItem item) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<int> deleteItineraryItem(int id) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<int> deleteItineraryItemsByDayPlanId(int dayPlanId) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<List<FavoritePlace>> getAllFavoritePlaces() async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<int> insertFavoritePlace(FavoritePlace favorite) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<int> deleteFavoritePlace(int id) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<FavoritePlace?> getFavoritePlaceById(int id) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<FavoritePlace?> getFavoritePlaceByLocation(double latitude, double longitude) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<List<StopPhoto>> getStopPhotosByItineraryItemId(int itineraryItemId) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<int> insertStopPhoto(StopPhoto photo) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<int> deleteStopPhoto(int id) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<int> deleteStopPhotosByItineraryItemId(int itineraryItemId) async => throw UnsupportedError('WebDatabase not available on this platform');

  @override
  Future<StopPhoto?> getStopPhotoById(int id) async => throw UnsupportedError('WebDatabase not available on this platform');
}

