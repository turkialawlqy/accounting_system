import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables.dart';

part 'journal_entries_dao.g.dart';

@DriftAccessor(tables: [JournalEntries, JournalEntryItems, Accounts])
class JournalEntriesDao extends DatabaseAccessor<AppDatabase> with _$JournalEntriesDaoMixin {
  JournalEntriesDao(super.db);

  Future<int> createEntry({
    required int fiscalYearId,
    required String description,
    String? referenceType,
    int? referenceId,
    required List<JournalEntryItemsCompanion> items,
  }) async {
    return await transaction(() async {
      final entryId = await into(journalEntries).insert(JournalEntriesCompanion(
        fiscalYearId: Value(fiscalYearId),
        description: Value(description),
        referenceType: Value(referenceType),
        referenceId: Value(referenceId),
        date: Value(DateTime.now()),
      ));

      for (final item in items) {
        await into(journalEntryItems).insert(item.copyWith(entryId: Value(entryId)));
        
        final debitValue = item.debit.present ? item.debit.value : 0.0;
        final creditValue = item.credit.present ? item.credit.value : 0.0;
        
        final amount = debitValue > 0 ? debitValue : creditValue;
        final isDebit = debitValue > 0;

        await db.accountsDao.updateBalances(
          item.accountId.value,
          amount,
          isDebit,
        );
      }
      return entryId;
    });
  }

  Future<List<JournalEntry>> getAllEntries() =>
      (select(journalEntries)..orderBy([(t) => OrderingTerm.desc(t.date)])).get();

  Future<List<TypedResult>> getEntryItems(int entryId) {
    final query = select(journalEntryItems).join([
      innerJoin(accounts, accounts.id.equalsExp(journalEntryItems.accountId)),
    ]);
    query.where(journalEntryItems.entryId.equals(entryId));
    return query.get();
  }
}
