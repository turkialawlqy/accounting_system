// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fiscal_years_dao.dart';

// ignore_for_file: type=lint
mixin _$FiscalYearsDaoMixin on DatabaseAccessor<AppDatabase> {
  $FiscalYearsTable get fiscalYears => attachedDatabase.fiscalYears;
  $RolesTable get roles => attachedDatabase.roles;
  $UsersTable get users => attachedDatabase.users;
  $JournalEntriesTable get journalEntries => attachedDatabase.journalEntries;
  $AccountsTable get accounts => attachedDatabase.accounts;
  $JournalEntryItemsTable get journalEntryItems =>
      attachedDatabase.journalEntryItems;
  FiscalYearsDaoManager get managers => FiscalYearsDaoManager(this);
}

class FiscalYearsDaoManager {
  final _$FiscalYearsDaoMixin _db;
  FiscalYearsDaoManager(this._db);
  $$FiscalYearsTableTableManager get fiscalYears =>
      $$FiscalYearsTableTableManager(_db.attachedDatabase, _db.fiscalYears);
  $$RolesTableTableManager get roles =>
      $$RolesTableTableManager(_db.attachedDatabase, _db.roles);
  $$UsersTableTableManager get users =>
      $$UsersTableTableManager(_db.attachedDatabase, _db.users);
  $$JournalEntriesTableTableManager get journalEntries =>
      $$JournalEntriesTableTableManager(
        _db.attachedDatabase,
        _db.journalEntries,
      );
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db.attachedDatabase, _db.accounts);
  $$JournalEntryItemsTableTableManager get journalEntryItems =>
      $$JournalEntryItemsTableTableManager(
        _db.attachedDatabase,
        _db.journalEntryItems,
      );
}
