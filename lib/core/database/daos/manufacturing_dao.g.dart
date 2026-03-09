// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'manufacturing_dao.dart';

// ignore_for_file: type=lint
mixin _$ManufacturingDaoMixin on DatabaseAccessor<AppDatabase> {
  $UnitsTable get units => attachedDatabase.units;
  $CategoriesTable get categories => attachedDatabase.categories;
  $AccountsTable get accounts => attachedDatabase.accounts;
  $ProductsTable get products => attachedDatabase.products;
  $BomsTable get boms => attachedDatabase.boms;
  $BomItemsTable get bomItems => attachedDatabase.bomItems;
  $FiscalYearsTable get fiscalYears => attachedDatabase.fiscalYears;
  $RolesTable get roles => attachedDatabase.roles;
  $UsersTable get users => attachedDatabase.users;
  $ProductionOrdersTable get productionOrders =>
      attachedDatabase.productionOrders;
  $ProductUnitsTable get productUnits => attachedDatabase.productUnits;
  $JournalEntriesTable get journalEntries => attachedDatabase.journalEntries;
  $JournalEntryItemsTable get journalEntryItems =>
      attachedDatabase.journalEntryItems;
  ManufacturingDaoManager get managers => ManufacturingDaoManager(this);
}

class ManufacturingDaoManager {
  final _$ManufacturingDaoMixin _db;
  ManufacturingDaoManager(this._db);
  $$UnitsTableTableManager get units =>
      $$UnitsTableTableManager(_db.attachedDatabase, _db.units);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db.attachedDatabase, _db.categories);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db.attachedDatabase, _db.accounts);
  $$ProductsTableTableManager get products =>
      $$ProductsTableTableManager(_db.attachedDatabase, _db.products);
  $$BomsTableTableManager get boms =>
      $$BomsTableTableManager(_db.attachedDatabase, _db.boms);
  $$BomItemsTableTableManager get bomItems =>
      $$BomItemsTableTableManager(_db.attachedDatabase, _db.bomItems);
  $$FiscalYearsTableTableManager get fiscalYears =>
      $$FiscalYearsTableTableManager(_db.attachedDatabase, _db.fiscalYears);
  $$RolesTableTableManager get roles =>
      $$RolesTableTableManager(_db.attachedDatabase, _db.roles);
  $$UsersTableTableManager get users =>
      $$UsersTableTableManager(_db.attachedDatabase, _db.users);
  $$ProductionOrdersTableTableManager get productionOrders =>
      $$ProductionOrdersTableTableManager(
        _db.attachedDatabase,
        _db.productionOrders,
      );
  $$ProductUnitsTableTableManager get productUnits =>
      $$ProductUnitsTableTableManager(_db.attachedDatabase, _db.productUnits);
  $$JournalEntriesTableTableManager get journalEntries =>
      $$JournalEntriesTableTableManager(
        _db.attachedDatabase,
        _db.journalEntries,
      );
  $$JournalEntryItemsTableTableManager get journalEntryItems =>
      $$JournalEntryItemsTableTableManager(
        _db.attachedDatabase,
        _db.journalEntryItems,
      );
}
