// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reports_dao.dart';

// ignore_for_file: type=lint
mixin _$ReportsDaoMixin on DatabaseAccessor<AppDatabase> {
  $AccountsTable get accounts => attachedDatabase.accounts;
  $CustomersTable get customers => attachedDatabase.customers;
  $FiscalYearsTable get fiscalYears => attachedDatabase.fiscalYears;
  $RolesTable get roles => attachedDatabase.roles;
  $UsersTable get users => attachedDatabase.users;
  $SaleInvoicesTable get saleInvoices => attachedDatabase.saleInvoices;
  $UnitsTable get units => attachedDatabase.units;
  $CategoriesTable get categories => attachedDatabase.categories;
  $ProductsTable get products => attachedDatabase.products;
  $SaleInvoiceItemsTable get saleInvoiceItems =>
      attachedDatabase.saleInvoiceItems;
  $SuppliersTable get suppliers => attachedDatabase.suppliers;
  $PurchaseInvoicesTable get purchaseInvoices =>
      attachedDatabase.purchaseInvoices;
  $JournalEntriesTable get journalEntries => attachedDatabase.journalEntries;
  $JournalEntryItemsTable get journalEntryItems =>
      attachedDatabase.journalEntryItems;
  ReportsDaoManager get managers => ReportsDaoManager(this);
}

class ReportsDaoManager {
  final _$ReportsDaoMixin _db;
  ReportsDaoManager(this._db);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db.attachedDatabase, _db.accounts);
  $$CustomersTableTableManager get customers =>
      $$CustomersTableTableManager(_db.attachedDatabase, _db.customers);
  $$FiscalYearsTableTableManager get fiscalYears =>
      $$FiscalYearsTableTableManager(_db.attachedDatabase, _db.fiscalYears);
  $$RolesTableTableManager get roles =>
      $$RolesTableTableManager(_db.attachedDatabase, _db.roles);
  $$UsersTableTableManager get users =>
      $$UsersTableTableManager(_db.attachedDatabase, _db.users);
  $$SaleInvoicesTableTableManager get saleInvoices =>
      $$SaleInvoicesTableTableManager(_db.attachedDatabase, _db.saleInvoices);
  $$UnitsTableTableManager get units =>
      $$UnitsTableTableManager(_db.attachedDatabase, _db.units);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db.attachedDatabase, _db.categories);
  $$ProductsTableTableManager get products =>
      $$ProductsTableTableManager(_db.attachedDatabase, _db.products);
  $$SaleInvoiceItemsTableTableManager get saleInvoiceItems =>
      $$SaleInvoiceItemsTableTableManager(
        _db.attachedDatabase,
        _db.saleInvoiceItems,
      );
  $$SuppliersTableTableManager get suppliers =>
      $$SuppliersTableTableManager(_db.attachedDatabase, _db.suppliers);
  $$PurchaseInvoicesTableTableManager get purchaseInvoices =>
      $$PurchaseInvoicesTableTableManager(
        _db.attachedDatabase,
        _db.purchaseInvoices,
      );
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
