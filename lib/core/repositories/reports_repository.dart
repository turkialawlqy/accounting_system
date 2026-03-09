import '../database/daos/reports_dao.dart';

class ReportsRepository {
  final ReportsDao _reportsDao;

  ReportsRepository(this._reportsDao);

  Future<double> getTotalSales({DateTime? from, DateTime? to, int? userId, bool viewAll = true}) =>
      _reportsDao.getTotalSales(from: from, to: to, userId: userId, viewAll: viewAll);

  Future<double> getTotalPurchases({DateTime? from, DateTime? to, int? userId, bool viewAll = true}) =>
      _reportsDao.getTotalPurchases(from: from, to: to, userId: userId, viewAll: viewAll);

  Future<double> getProfit({DateTime? from, DateTime? to, int? userId, bool viewAll = true}) =>
      _reportsDao.getProfit(from: from, to: to, userId: userId, viewAll: viewAll);

  Future<double> getTotalCustomerBalance() => _reportsDao.getTotalCustomerBalance();

  Future<double> getTotalSupplierBalance() => _reportsDao.getTotalSupplierBalance();

  Future<double> getTotalInventoryValue() => _reportsDao.getTotalInventoryValue();

  Future<Map<DateTime, double>> getLast7DaysSales({int? userId, bool viewAll = true}) => 
      _reportsDao.getLast7DaysSales(userId: userId, viewAll: viewAll);

  Future<List<dynamic>> getAccountLedger(int accountId, {DateTime? from, DateTime? to}) =>
      _reportsDao.getAccountLedger(accountId, from: from, to: to);

  Future<Map<String, double>> getVatSummary({required DateTime from, required DateTime to, int? userId, bool viewAll = true}) =>
      _reportsDao.getVatSummary(from: from, to: to, userId: userId, viewAll: viewAll);
}
