import '../database/app_database.dart';
import '../database/daos/journal_entries_dao.dart';
import 'package:drift/drift.dart';

class JournalRepository {
  final JournalEntriesDao _journalEntriesDao;

  JournalRepository(this._journalEntriesDao);

  Future<List<JournalEntry>> getAllEntries() => _journalEntriesDao.getAllEntries();

  Future<List<TypedResult>> getEntryItems(int entryId) => _journalEntriesDao.getEntryItems(entryId);

  Future<int> createManualEntry({
    required int fiscalYearId,
    required String description,
    required List<JournalEntryItemsCompanion> items,
  }) => _journalEntriesDao.createEntry(
    fiscalYearId: fiscalYearId,
    description: description,
    referenceType: 'manual',
    items: items,
  );
}
