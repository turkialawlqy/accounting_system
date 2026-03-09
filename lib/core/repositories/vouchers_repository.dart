import '../database/app_database.dart';
import '../database/daos/vouchers_dao.dart';
import 'package:drift/drift.dart';

class VouchersRepository {
  final VouchersDao _vouchersDao;

  VouchersRepository(this._vouchersDao);

  Future<List<Voucher>> getAllVouchers() => _vouchersDao.getAllVouchers();

  Stream<List<Voucher>> watchAllVouchers() => _vouchersDao.watchAllVouchers();

  Future<int> createVoucher(VouchersCompanion voucher) => _vouchersDao.createVoucher(voucher);
}
