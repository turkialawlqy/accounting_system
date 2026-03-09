import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import '../app_database.dart';
import '../tables.dart';

part 'invoices_dao.g.dart';

@DriftAccessor(tables: [
  SaleInvoices,
  SaleInvoiceItems,
  PurchaseInvoices,
  PurchaseInvoiceItems,
  Payments,
  Customers,
  Suppliers,
  AppSettings,
  Products,
  Units,
  ProductUnits,
])
class InvoicesDao extends DatabaseAccessor<AppDatabase> with _$InvoicesDaoMixin {
  InvoicesDao(super.db);

  // --- Sale Invoices ---
  Future<List<SaleInvoice>> getAllSaleInvoices() =>
      (select(saleInvoices)..orderBy([(i) => OrderingTerm.desc(i.date)])).get();

  Stream<List<SaleInvoice>> watchAllSaleInvoices() =>
      (select(saleInvoices)..orderBy([(i) => OrderingTerm.desc(i.date)])).watch();

  Future<SaleInvoice?> getSaleInvoiceById(int id) =>
      (select(saleInvoices)..where((i) => i.id.equals(id))).getSingleOrNull();

  Future<List<TypedResult>> getSaleInvoiceItemsWithProducts(int invoiceId) {
    final query = select(saleInvoiceItems).join([
      innerJoin(products, products.id.equalsExp(saleInvoiceItems.productId)),
      leftOuterJoin(units, units.id.equalsExp(saleInvoiceItems.unitId)),
    ]);
    query.where(saleInvoiceItems.invoiceId.equals(invoiceId));
    return query.get();
  }

  Future<List<SaleInvoiceItem>> getSaleInvoiceItems(int invoiceId) =>
      (select(saleInvoiceItems)
            ..where((item) => item.invoiceId.equals(invoiceId)))
          .get();

  Future<int> insertSaleInvoice(SaleInvoicesCompanion invoice) =>
      into(saleInvoices).insert(invoice);

  Future<int> insertSaleInvoiceItem(SaleInvoiceItemsCompanion item) =>
      into(saleInvoiceItems).insert(item);

  // --- Purchase Invoices ---
  Future<List<PurchaseInvoice>> getAllPurchaseInvoices() =>
      (select(purchaseInvoices)..orderBy([(i) => OrderingTerm.desc(i.date)])).get();

  Stream<List<PurchaseInvoice>> watchAllPurchaseInvoices() =>
      (select(purchaseInvoices)..orderBy([(i) => OrderingTerm.desc(i.date)])).watch();

  Future<List<TypedResult>> getPurchaseInvoiceItemsWithProducts(int invoiceId) {
    final query = select(purchaseInvoiceItems).join([
      innerJoin(products, products.id.equalsExp(purchaseInvoiceItems.productId)),
      leftOuterJoin(units, units.id.equalsExp(purchaseInvoiceItems.unitId)),
    ]);
    query.where(purchaseInvoiceItems.invoiceId.equals(invoiceId));
    return query.get();
  }

  Future<List<PurchaseInvoiceItem>> getPurchaseInvoiceItems(int invoiceId) =>
      (select(purchaseInvoiceItems)
            ..where((item) => item.invoiceId.equals(invoiceId)))
          .get();

  Future<int> insertPurchaseInvoice(PurchaseInvoicesCompanion invoice) =>
      into(purchaseInvoices).insert(invoice);

  Future<int> insertPurchaseInvoiceItem(PurchaseInvoiceItemsCompanion item) =>
      into(purchaseInvoiceItems).insert(item);

  String _calculateInvoiceHash(SaleInvoice invoice, String? previousHash) {
    final data = "${invoice.invoiceNumber}${invoice.date.toIso8601String()}${invoice.total}${previousHash ?? '0'}";
    return sha256.convert(utf8.encode(data)).toString();
  }

  Future<void> createFullSaleInvoice({
    required SaleInvoicesCompanion invoice,
    required List<SaleInvoiceItemsCompanion> items,
  }) async {
    await transaction(() async {
      final fiscalYear = await db.fiscalYearsDao.getActiveYear();
      if (fiscalYear == null) throw Exception('لا توجد سنة مالية مفتوحة');

      final settings = await db.settingsDao.getSettings();
      final valuationMethod = settings?.valuationMethod ?? 'WAC';

      final uuid = const Uuid().v4();
      final lastInvoice = await (select(saleInvoices)..orderBy([(t) => OrderingTerm.desc(t.id)])..limit(1)).getSingleOrNull();
      final previousHash = lastInvoice?.invoiceHash ?? '0000000000000000000000000000000000000000000000000000000000000000';
      final nextCounter = (lastInvoice?.invoiceCounter ?? 0) + 1;

      final invoiceId = await insertSaleInvoice(invoice.copyWith(
        fiscalYearId: Value(fiscalYear.id),
        uuid: Value(uuid),
        invoiceCounter: Value(nextCounter),
        previousInvoiceHash: Value(previousHash),
      ));

      final savedInvoice = await getSaleInvoiceById(invoiceId);
      if (savedInvoice != null) {
        final currentHash = _calculateInvoiceHash(savedInvoice, previousHash);
        await (update(saleInvoices)..where((t) => t.id.equals(invoiceId)))
            .write(SaleInvoicesCompanion(invoiceHash: Value(currentHash)));
      }

      double totalInvoiceCost = 0;

      for (final item in items) {
        double itemCost = 0;
        final product = await db.productsDao.getProductById(item.productId.value);
        if (product == null) continue;

        final conversionFactor = item.conversionFactor.value;
        final qtyInBaseUnit = item.quantity.value * conversionFactor;

        if (valuationMethod == 'FIFO') {
          double qtyToSell = qtyInBaseUnit;
          final purchaseBatches = await (select(purchaseInvoiceItems)
            ..where((p) => p.productId.equals(product.id) & p.remainingQuantity.isBiggerThan(const Constant(0)))
            ..orderBy([(p) => OrderingTerm.asc(p.id)])).get();

          for (final batch in purchaseBatches) {
            if (qtyToSell <= 0) break;
            double takeFromBatch = (batch.remainingQuantity < qtyToSell) ? batch.remainingQuantity : qtyToSell;
            itemCost += takeFromBatch * (batch.price / batch.conversionFactor);
            qtyToSell -= takeFromBatch;
            await (update(purchaseInvoiceItems)..where((p) => p.id.equals(batch.id)))
                .write(PurchaseInvoiceItemsCompanion(remainingQuantity: Value(batch.remainingQuantity - takeFromBatch)));
          }
          if (qtyToSell > 0) itemCost += qtyToSell * product.purchasePrice;
        } else {
          itemCost = product.averageCost * qtyInBaseUnit;
        }

        totalInvoiceCost += itemCost;
        await insertSaleInvoiceItem(item.copyWith(
          invoiceId: Value(invoiceId),
          costPrice: Value(itemCost / item.quantity.value),
        ));
        await db.productsDao.updateProductStock(product.id, -qtyInBaseUnit);
      }

      // Accounting entries...
      final salesAccount = await db.accountsDao.getAccountByCode('4101');
      final cashAccount = await db.accountsDao.getAccountByCode('1101');
      final inventoryAccount = await db.accountsDao.getAccountByCode('1102');
      final cogsAccount = await db.accountsDao.getAccountByCode('5101');

      int? customerAccountId;
      if (invoice.customerId.value != null) {
        final customer = await db.customersDao.getCustomerById(invoice.customerId.value!);
        customerAccountId = customer?.accountId;
      }

      final debitAccountId = customerAccountId ?? cashAccount?.id;

      if (salesAccount != null && debitAccountId != null) {
        final entryItems = <JournalEntryItemsCompanion>[
          JournalEntryItemsCompanion(accountId: Value(debitAccountId), debit: Value(invoice.total.value)),
          JournalEntryItemsCompanion(accountId: Value(salesAccount.id), credit: Value(invoice.total.value)),
        ];

        if (customerAccountId != null && invoice.paid.value > 0 && cashAccount != null) {
          entryItems.add(JournalEntryItemsCompanion(accountId: Value(cashAccount.id), debit: Value(invoice.paid.value)));
          entryItems.add(JournalEntryItemsCompanion(accountId: Value(customerAccountId), credit: Value(invoice.paid.value)));
        }

        if (inventoryAccount != null && cogsAccount != null) {
          entryItems.add(JournalEntryItemsCompanion(accountId: Value(cogsAccount.id), debit: Value(totalInvoiceCost)));
          entryItems.add(JournalEntryItemsCompanion(accountId: Value(inventoryAccount.id), credit: Value(totalInvoiceCost)));
        }

        await db.journalEntriesDao.createEntry(
          fiscalYearId: fiscalYear.id,
          description: 'فاتورة مبيعات رقم ${invoice.invoiceNumber.value}',
          referenceType: 'sale',
          referenceId: invoiceId,
          items: entryItems,
        );
      }

      if (invoice.customerId.value != null && invoice.remaining.value > 0) {
        await db.customersDao.updateCustomerBalance(invoice.customerId.value!, invoice.remaining.value);
      }
    });
  }

  Future<void> createFullPurchaseInvoice({
    required PurchaseInvoicesCompanion invoice,
    required List<PurchaseInvoiceItemsCompanion> items,
  }) async {
    await transaction(() async {
      final fiscalYear = await db.fiscalYearsDao.getActiveYear();
      if (fiscalYear == null) throw Exception('لا توجد سنة مالية مفتوحة');

      final settings = await db.settingsDao.getSettings();
      final valuationMethod = settings?.valuationMethod ?? 'WAC';

      final invoiceId = await insertPurchaseInvoice(invoice.copyWith(
        fiscalYearId: Value(fiscalYear.id),
      ));

      for (final item in items) {
        final conversionFactor = item.conversionFactor.value;
        final qtyInBaseUnit = item.quantity.value * conversionFactor;
        
        await insertPurchaseInvoiceItem(item.copyWith(
          invoiceId: Value(invoiceId), 
          remainingQuantity: Value(qtyInBaseUnit),
        ));

        final product = await db.productsDao.getProductById(item.productId.value);
        if (product != null) {
          final priceInBaseUnit = item.price.value / conversionFactor;

          if (valuationMethod == 'WAC') {
            final totalQty = product.stock + qtyInBaseUnit;
            if (totalQty > 0) {
              final newAverageCost = ((product.stock * product.averageCost) + (qtyInBaseUnit * priceInBaseUnit)) / totalQty;
              await (update(db.products)..where((p) => p.id.equals(product.id)))
                  .write(ProductsCompanion(
                    averageCost: Value(newAverageCost), 
                    purchasePrice: Value(priceInBaseUnit),
                  ));
            }
          }
          await db.productsDao.updateProductStock(product.id, qtyInBaseUnit);
        }
      }

      final inventoryAccount = await db.accountsDao.getAccountByCode('1102');
      final cashAccount = await db.accountsDao.getAccountByCode('1101');

      int? supplierAccountId;
      if (invoice.supplierId.value != null) {
        final supplier = await db.suppliersDao.getSupplierById(invoice.supplierId.value!);
        supplierAccountId = supplier?.accountId;
      }

      final creditAccountId = supplierAccountId ?? cashAccount?.id;

      if (inventoryAccount != null && creditAccountId != null) {
        final entryItems = <JournalEntryItemsCompanion>[
          JournalEntryItemsCompanion(accountId: Value(inventoryAccount.id), debit: Value(invoice.total.value)),
          JournalEntryItemsCompanion(accountId: Value(creditAccountId), credit: Value(invoice.total.value)),
        ];

        if (supplierAccountId != null && invoice.paid.value > 0 && cashAccount != null) {
          entryItems.add(JournalEntryItemsCompanion(accountId: Value(supplierAccountId), debit: Value(invoice.paid.value)));
          entryItems.add(JournalEntryItemsCompanion(accountId: Value(cashAccount.id), credit: Value(invoice.paid.value)));
        }

        await db.journalEntriesDao.createEntry(
          fiscalYearId: fiscalYear.id,
          description: 'فاتورة مشتريات رقم ${invoice.invoiceNumber.value}',
          referenceType: 'purchase',
          referenceId: invoiceId,
          items: entryItems,
        );
      }

      if (invoice.supplierId.value != null && invoice.remaining.value > 0) {
        await db.suppliersDao.updateSupplierBalance(invoice.supplierId.value!, invoice.remaining.value);
      }
    });
  }

  Future<List<Payment>> getAllPayments() =>
      (select(payments)..orderBy([(p) => OrderingTerm.desc(p.date)])).get();

  Future<int> insertPayment(PaymentsCompanion payment) =>
      into(payments).insert(payment);
}
