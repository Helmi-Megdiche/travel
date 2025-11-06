import '../models/place.dart';
import '../models/journal_entry.dart';
import '../models/day_plan.dart';
import '../models/itinerary_item.dart';

// Platform-agnostic database interface
abstract class IDatabase {
  Future<List<Place>> getAllPlaces();
  Future<int> insertPlace(Place place);
  Future<int> updatePlace(Place place);
  Future<int> deletePlace(int id);
  Future<List<Place>> getFavoritePlaces();
  
  Future<List<JournalEntry>> getAllJournalEntries();
  Future<int> insertJournalEntry(JournalEntry entry);
  Future<int> updateJournalEntry(JournalEntry entry);
  Future<int> deleteJournalEntry(int id);

  // Day Plans operations
  Future<List<DayPlan>> getAllDayPlans();
  Future<int> insertDayPlan(DayPlan plan);
  Future<int> updateDayPlan(DayPlan plan);
  Future<int> deleteDayPlan(int id);
  Future<DayPlan?> getDayPlanById(int id);

  // Itinerary Items operations
  Future<List<ItineraryItem>> getItineraryItemsByDayPlanId(int dayPlanId);
  Future<int> insertItineraryItem(ItineraryItem item);
  Future<int> updateItineraryItem(ItineraryItem item);
  Future<int> deleteItineraryItem(int id);
  Future<int> deleteItineraryItemsByDayPlanId(int dayPlanId);
}

