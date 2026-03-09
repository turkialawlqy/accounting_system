import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables.dart';

part 'reports_dao.g.dart';

@DriftAccessor(tables: [
  SaleInvoices,
  SaleInvoiceItems,
  PurchaseInvoices,
  Customers,
  Suppliers,
  Products,
  JournalEntries,
  JournalEntryItems,
  Accounts,
])
class ReportsDao extends DatabaseAccessor<AppDatabase> with _$ReportsDaoMixin {
  ReportsDao(super.db);

  /// إجمالي المبيعات مع مراعاة الصلاحيات
  Future<double> getTotalSales({DateTime? from, DateTime? to, int? userId, bool viewAll = true}) async {
    var query = select(saleInvoices);
    if (from != null && to != null) {
      query = query..where((i) => i.date.isBetweenValues(from, to));
    }
    if (!viewAll && userId != null) {
      query = query..where((i) => i.createdBy.equals(userId));
    }
    final invoices = await query.get();
    double total = 0.0;
    for (final i in invoices) {
      total += i.total;
    }
    return total;
  }

  /// إجمالي المشتريات مع مراعاة الصلاحيات
  Future<double> getTotalPurchases({DateTime? from, DateTime? to, int? userId, bool viewAll = true}) async {
    var query = select(purchaseInvoices);
    if (from != null && to != null) {
      query = query..where((i) => i.date.isBetweenValues(from, to));
    }
    if (!viewAll && userId != null) {
      query = query..where((i) => i.createdBy.equals(userId));
    }
    final invoices = await query.get();
    double total = 0.0;
    for (final i in invoices) {
      total += i.total;
    }
    return total;
  }

  /// حساب الأرباح الحقيقية مع مراعاة الصلاحيات
  Future<double> getProfit({DateTime? from, DateTime? to, int? userId, bool viewAll = true}) async {
    final query = select(saleInvoices).join([
      innerJoin(saleInvoiceItems, saleInvoiceItems.invoiceId.equalsExp(saleInvoices.id)),
    ]);

    if (from != null && to != null) {
      query.where(saleInvoices.date.isBetweenValues(from, to));
    }
    if (!viewAll && userId != null) {
      query.where(saleInvoices.createdBy.equals(userId));
    }

    final rows = await query.get();
    double totalProfit = 0.0;

    for (final row in rows) {
      final item = row.readTable(saleInvoiceItems);
      // الربح لكل بند = (سعر البيع للبند - تكلفة البند) * الكمية المباعة
      // ملاحظة: costPrice في saleInvoiceItems مخزن لكل وحدة تم بيعها (أي للوحدة المختارة)
      totalProfit += (item.price - item.costPrice) * item.quantity;
    }

    final invoicesQuery = select(saleInvoices);
    if (from != null && to != null) {
      invoicesQuery.where((i) => i.date.isBetweenValues(from, to));
    }
    if (!viewAll && userId != null) {
      invoicesQuery.where((i) => i.createdBy.equals(userId));
    }
    
    final invoices = await invoicesQuery.get();
    double totalDiscounts = 0.0;
    for (final i in invoices) {
      totalDiscounts += i.discount;
    }

    return totalProfit - totalDiscounts;
  }

  /// ملخص ضريبة القيمة المضافة (VAT Report) مع مراعاة الصلاحيات
  Future<Map<String, double>> getVatSummary({required DateTime from, required DateTime to, int? userId, bool viewAll = true}) async {
    var sQuery = select(saleInvoices)..where((i) => i.date.isBetweenValues(from, to));
    if (!viewAll && userId != null) {
      sQuery = sQuery..where((i) => i.createdBy.equals(userId));
    }
    final salesInvoices = await sQuery.get();
    
    double outputVat = 0;
    double taxableSales = 0;
    for (var i in salesInvoices) {
      outputVat += i.tax;
      taxableSales += i.subtotal;
    }

    var pQuery = select(purchaseInvoices)..where((i) => i.date.isBetweenValues(from, to));
    if (!viewAll && userId != null) {
      pQuery = pQuery..where((i) => i.createdBy.equals(userId));
    }
    final purchaseInvs = await pQuery.get();
    
    double inputVat = 0;
    double taxablePurchases = 0;
    for (var i in purchaseInvs) {
      inputVat += i.tax;
      taxablePurchases += i.subtotal;
    }

    return {
      'taxableSales': taxableSales,
      'outputVat': outputVat,
      'taxablePurchases': taxablePurchases,
      'inputVat': inputVat,
      'netVat': outputVat - inputVat,
    };
  }

  Future<double> getTotalCustomerBalance() async {
    final all = await db.customersDao.getAllCustomers();
    double total = 0.0;
    for (final c in all) {
      total += c.balance;
    }
    return total;
  }

  Future<double> getTotalSupplierBalance() async {
    final all = await db.suppliersDao.getAllSuppliers();
    double total = 0.0;
    for (final s in all) {
      total += s.balance;
    }
    return total;
  }

  Future<double> getTotalInventoryValue() async {
    final all = await db.productsDao.getAllProducts();
    double total = 0.0;
    for (final p in all) {
      // المخزون دائماً بالوحدة الأساسية، وتكلفة الوحدة الأساسية هي averageCost
      total += (p.stock * p.averageCost);
    }
    return total;
  }

  Future<Map<DateTime, double>> getLast7DaysSales({int? userId, bool viewAll = true}) async {
    final now = DateTime.now();
    final result = <DateTime, double>{};
    for (int i = 6; i >= 0; i--) {
      final day = DateTime(now.year, now.month, now.day - i);
      final nextDay = day.add(const Duration(days: 1));
      final total = await getTotalSales(from: day, to: nextDay, userId: userId, viewAll: viewAll);
      result[day] = total;
    }
    return result;
  }

  Future<List<TypedResult>> getAccountLedger(int accountId, {DateTime? from, DateTime? to}) async {
    final query = select(db.journalEntryItems).join([
      innerJoin(db.journalEntries, db.journalEntries.id.equalsExp(db.journalEntryItems.entryId)),
    ]);

    query.where(db.journalEntryItems.accountId.equals(accountId));
    if (from != null && to != null) {
      query.where(db.journalEntries.date.isBetweenValues(from, to));
    }
    query.orderBy([OrderingTerm.asc(db.journalEntries.date)]);

    return await query.get();
  }

  Future<List<Account>> getTrialBalance() async {
    return await db.accountsDao.getAllAccounts();
  }
}
