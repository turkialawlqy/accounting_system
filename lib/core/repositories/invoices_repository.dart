import '../database/app_database.dart';
import '../database/daos/invoices_dao.dart';

class InvoicesRepository {
  final InvoicesDao _invoicesDao;

  InvoicesRepository(this._invoicesDao);

  // Sale Invoices
  Future<List<SaleInvoice>> getAllSaleInvoices() => _invoicesDao.getAllSaleInvoices();
  Stream<List<SaleInvoice>> watchAllSaleInvoices() => _invoicesDao.watchAllSaleInvoices();
  Future<SaleInvoice?> getSaleInvoiceById(int id) => _invoicesDao.getSaleInvoiceById(id);
  Future<List<SaleInvoiceItem>> getSaleInvoiceItems(int invoiceId) => _invoicesDao.getSaleInvoiceItems(invoiceId);
  
  Future<void> createSaleInvoice({
    required SaleInvoicesCompanion invoice,
    required List<SaleInvoiceItemsCompanion> items,
  }) => _invoicesDao.createFullSaleInvoice(invoice: invoice, items: items);

  // Purchase Invoices
  Future<List<PurchaseInvoice>> getAllPurchaseInvoices() => _invoicesDao.getAllPurchaseInvoices();
  Stream<List<PurchaseInvoice>> watchAllPurchaseInvoices() => _invoicesDao.watchAllPurchaseInvoices();

  Future<void> createPurchaseInvoice({
    required PurchaseInvoicesCompanion invoice,
    required List<PurchaseInvoiceItemsCompanion> items,
  }) => _invoicesDao.createFullPurchaseInvoice(invoice: invoice, items: items);

  // Payments
  Future<List<Payment>> getAllPayments() => _invoicesDao.getAllPayments();
  Future<int> addPayment(PaymentsCompanion payment) => _invoicesDao.insertPayment(payment);
}
