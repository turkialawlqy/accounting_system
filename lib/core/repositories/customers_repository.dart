import 'package:drift/drift.dart';
import '../database/app_database.dart';
import '../database/daos/customers_dao.dart';
import '../error/failures.dart';
import '../di/injection.dart';

class CustomersRepository {
  final CustomersDao _customersDao;

  CustomersRepository(this._customersDao);

  Future<List<Customer>> getAllCustomers() => _customersDao.getAllCustomers();

  Stream<List<Customer>> watchAllCustomers() => _customersDao.watchAllCustomers();

  Future<Customer?> getCustomerById(int id) => _customersDao.getCustomerById(id);

  Future<int> addCustomer(CustomersCompanion customer) async {
    _validateCustomer(customer);
    
    final db = sl<AppDatabase>();
    
    // 1. الحصول على حساب "ذمم العملاء" الرئيسي (1103)
    final parentAccount = await db.accountsDao.getAccountByCode('1103');
    if (parentAccount == null) throw Exception('حساب ذمم العملاء غير موجود في الدليل');

    // 2. توليد كود حساب فرعي للعميل الجديد
    final accountCode = await db.accountsDao.generateNextCode(parentAccount.id, 'Assets');
    
    // 3. إنشاء الحساب المالي للعميل في دليل الحسابات
    final accountId = await db.accountsDao.insertAccount(AccountsCompanion(
      code: Value(accountCode),
      name: customer.name,
      parentId: Value(parentAccount.id),
      type: const Value('Assets'),
      isGroup: const Value(false),
    ));

    // 4. حفظ العميل مع ربطه بالحساب المالي الجديد
    return await _customersDao.insertCustomer(customer.copyWith(
      accountId: Value(accountId),
    ));
  }

  Future<bool> updateCustomer(CustomersCompanion customer) async {
    _validateCustomer(customer);
    return await _customersDao.updateCustomer(customer);
  }

  Future<int> deleteCustomer(int id) => _customersDao.deleteCustomer(id);

  Future<void> updateBalance(int id, double amount) => _customersDao.updateCustomerBalance(id, amount);

  void _validateCustomer(CustomersCompanion customer) {
    if (customer.name.value.isEmpty) {
      throw ValidationFailure('اسم العميل لا يمكن أن يكون فارغاً');
    }
  }
}
