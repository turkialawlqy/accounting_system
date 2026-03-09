import 'package:drift/drift.dart';
import '../database/app_database.dart';
import '../database/daos/suppliers_dao.dart';
import '../error/failures.dart';
import '../di/injection.dart';

class SuppliersRepository {
  final SuppliersDao _suppliersDao;

  SuppliersRepository(this._suppliersDao);

  Future<List<Supplier>> getAllSuppliers() => _suppliersDao.getAllSuppliers();

  Stream<List<Supplier>> watchAllSuppliers() => _suppliersDao.watchAllSuppliers();

  Future<Supplier?> getSupplierById(int id) => _suppliersDao.getSupplierById(id);

  Future<int> addSupplier(SuppliersCompanion supplier) async {
    _validateSupplier(supplier);
    
    final db = sl<AppDatabase>();
    
    // 1. الحصول على حساب "ذمم الموردين" الرئيسي (2101)
    final parentAccount = await db.accountsDao.getAccountByCode('2101');
    if (parentAccount == null) throw Exception('حساب ذمم الموردين غير موجود في الدليل');

    // 2. توليد كود حساب فرعي للمورد الجديد
    final accountCode = await db.accountsDao.generateNextCode(parentAccount.id, 'Liabilities');
    
    // 3. إنشاء الحساب المالي للمورد في دليل الحسابات
    final accountId = await db.accountsDao.insertAccount(AccountsCompanion(
      code: Value(accountCode),
      name: supplier.name,
      parentId: Value(parentAccount.id),
      type: const Value('Liabilities'),
      isGroup: const Value(false),
    ));

    // 4. حفظ المورد مع ربطه بالحساب المالي الجديد
    return await _suppliersDao.insertSupplier(supplier.copyWith(
      accountId: Value(accountId),
    ));
  }

  Future<bool> updateSupplier(SuppliersCompanion supplier) async {
    _validateSupplier(supplier);
    return await _suppliersDao.updateSupplier(supplier);
  }

  Future<int> deleteSupplier(int id) => _suppliersDao.deleteSupplier(id);

  Future<void> updateBalance(int id, double amount) => _suppliersDao.updateSupplierBalance(id, amount);

  void _validateSupplier(SuppliersCompanion supplier) {
    if (supplier.name.value.isEmpty) {
      throw ValidationFailure('اسم المورد لا يمكن أن يكون فارغاً');
    }
  }
}
