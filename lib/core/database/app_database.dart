import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'tables.dart';
import 'daos/customers_dao.dart';
import 'daos/suppliers_dao.dart';
import 'daos/products_dao.dart';
import 'daos/invoices_dao.dart';
import 'daos/reports_dao.dart';
import 'daos/accounts_dao.dart';
import 'daos/fiscal_years_dao.dart';
import 'daos/journal_entries_dao.dart';
import 'daos/vouchers_dao.dart';
import 'daos/settings_dao.dart';
import 'daos/users_dao.dart';
import 'daos/roles_dao.dart';
import 'daos/manufacturing_dao.dart';
import 'daos/payroll_dao.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Accounts,
    FiscalYears,
    JournalEntries,
    JournalEntryItems,
    Vouchers,
    Customers,
    Suppliers,
    Categories,
    Products,
    Units,
    ProductUnits,
    SaleInvoices,
    SaleInvoiceItems,
    PurchaseInvoices,
    PurchaseInvoiceItems,
    Payments,
    AppSettings,
    Users,
    Roles,
    RolePermissions,
    Boms,
    BomItems,
    ProductionOrders,
    Employees,
    SalarySlips,
    SalarySlipItems,
  ],
  daos: [
    AccountsDao,
    FiscalYearsDao,
    JournalEntriesDao,
    VouchersDao,
    CustomersDao,
    SuppliersDao,
    ProductsDao,
    InvoicesDao,
    ReportsDao,
    SettingsDao,
    UsersDao,
    RolesDao,
    ManufacturingDao,
    PayrollDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 10; // تم رفع الإصدار إلى 10 لدعم نظام الرواتب

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (m) async {
        await m.createAll();
      },
      onUpgrade: (m, from, to) async {
        if (from < 10) {
           for (final table in allTables) {
            await m.deleteTable(table.actualTableName);
          }
          await m.createAll();
        }
      },
      beforeOpen: (details) async {
        await customStatement('PRAGMA foreign_keys = ON');
      },
    );
  }

  static QueryExecutor _openConnection() {
    return LazyDatabase(() async {
      try {
        final dbFolder = await getApplicationSupportDirectory();
        final file = File(p.join(dbFolder.path, 'accounting_system.sqlite'));
        return NativeDatabase(file);
      } catch (e) {
        final file = File('accounting_system.sqlite');
        return NativeDatabase(file);
      }
    });
  }
}
