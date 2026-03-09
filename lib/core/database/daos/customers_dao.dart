import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables.dart';

part 'customers_dao.g.dart';

@DriftAccessor(tables: [Customers, Accounts])
class CustomersDao extends DatabaseAccessor<AppDatabase> with _$CustomersDaoMixin {
  CustomersDao(super.db);

  // جلب كافة العملاء مع أرصدتهم من دليل الحسابات
  Future<List<TypedResult>> getAllCustomersWithBalance() {
    final query = select(customers).join([
      leftOuterJoin(accounts, accounts.id.equalsExp(customers.accountId)),
    ]);
    return query.get();
  }

  // الاستماع المباشر للتغيرات (Reactive)
  Stream<List<TypedResult>> watchAllCustomersWithBalance() {
    final query = select(customers).join([
      leftOuterJoin(accounts, accounts.id.equalsExp(customers.accountId)),
    ]);
    return query.watch();
  }

  Future<List<Customer>> getAllCustomers() => select(customers).get();

  Stream<List<Customer>> watchAllCustomers() => select(customers).watch();

  Future<Customer?> getCustomerById(int id) =>
      (select(customers)..where((c) => c.id.equals(id))).getSingleOrNull();

  Future<int> insertCustomer(CustomersCompanion customer) =>
      into(customers).insert(customer);

  Future<bool> updateCustomer(CustomersCompanion customer) =>
      update(customers).replace(customer);

  Future<int> deleteCustomer(int id) =>
      (delete(customers)..where((c) => c.id.equals(id))).go();

  // تم إيقاف هذه الدالة لأن النظام أصبح يعتمد على القيود المحاسبية لتحديث الأرصدة
  Future<void> updateCustomerBalance(int id, double amount) async {
    // الرصيد الآن يُحدث آلياً عبر القيود في جدول الحسابات
  }
}
