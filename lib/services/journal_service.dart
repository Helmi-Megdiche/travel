import '../database/database_factory.dart';
import '../models/journal_entry.dart';

class JournalService {
  final _database = DatabaseFactory.getDatabase();

  Future<int> insert(JournalEntry entry) async {
    return await _database.insertJournalEntry(entry);
  }

  Future<List<JournalEntry>> getAll() async {
    return await _database.getAllJournalEntries();
  }

  Future<JournalEntry?> getById(int id) async {
    final entries = await getAll();
    try {
      return entries.firstWhere((e) => e.id == id);
    } catch (e) {
      return null;
    }
  }

  Future<int> update(JournalEntry entry) async {
    return await _database.updateJournalEntry(entry);
  }

  Future<int> delete(int id) async {
    return await _database.deleteJournalEntry(id);
  }
}

