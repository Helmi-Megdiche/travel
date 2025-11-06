import '../database/database_factory.dart';
import '../models/day_plan.dart';
import '../models/itinerary_item.dart';

class DayPlanService {
  final _database = DatabaseFactory.getDatabase();

  // Day Plans CRUD
  Future<List<DayPlan>> getAllDayPlans() async {
    return await _database.getAllDayPlans();
  }

  Future<DayPlan?> getDayPlanById(int id) async {
    return await _database.getDayPlanById(id);
  }

  Future<int> insertDayPlan(DayPlan plan) async {
    return await _database.insertDayPlan(plan);
  }

  Future<int> updateDayPlan(DayPlan plan) async {
    return await _database.updateDayPlan(plan);
  }

  Future<int> deleteDayPlan(int id) async {
    return await _database.deleteDayPlan(id);
  }

  // Itinerary Items CRUD
  Future<List<ItineraryItem>> getItineraryItemsByDayPlanId(int dayPlanId) async {
    return await _database.getItineraryItemsByDayPlanId(dayPlanId);
  }

  Future<int> insertItineraryItem(ItineraryItem item) async {
    return await _database.insertItineraryItem(item);
  }

  Future<int> updateItineraryItem(ItineraryItem item) async {
    return await _database.updateItineraryItem(item);
  }

  Future<int> deleteItineraryItem(int id) async {
    return await _database.deleteItineraryItem(id);
  }

  Future<int> deleteItineraryItemsByDayPlanId(int dayPlanId) async {
    return await _database.deleteItineraryItemsByDayPlanId(dayPlanId);
  }

  // Helper methods
  Future<void> deleteDayPlanWithItems(int id) async {
    await _database.deleteItineraryItemsByDayPlanId(id);
    await _database.deleteDayPlan(id);
  }
}

