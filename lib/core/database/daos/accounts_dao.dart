import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables.dart';

part 'accounts_dao.g.dart';

@DriftAccessor(tables: [Accounts])
class AccountsDao extends DatabaseAccessor<AppDatabase> with _$AccountsDaoMixin {
  AccountsDao(super.db);

  Future<List<Account>> getAllAccounts() => select(accounts).get();

  Future<Account?> getAccountByCode(String code) =>
      (select(accounts)..where((a) => a.code.equals(code))).getSingleOrNull();

  Future<int> insertAccount(AccountsCompanion account) =>
      into(accounts).insert(account);

  Future<bool> updateAccount(AccountsCompanion account) =>
      update(accounts).replace(account);

  Future<int> deleteAccount(int id) =>
      (delete(accounts)..where((a) => a.id.equals(id))).go();

  Future<List<Account>> getSubAccounts(int parentId) =>
      (select(accounts)..where((a) => a.parentId.equals(parentId))).get();

  // توليد كود الحساب تلقائياً بناءً على الأب
  Future<String> generateNextCode(int? parentId, String? type) async {
    if (parentId == null) {
      // إذا كان حساباً رئيسياً جديداً (أصول، خصوم، إلخ)
      final prefix = {
        'Assets': '1',
        'Liabilities': '2',
        'Equity': '3',
        'Revenue': '4',
        'Expenses': '5'
      }[type] ?? '9';
      
      // تصحيح الخطأ: استخدام like بدلاً من startsWith
      final query = select(accounts)..where((a) => a.parentId.isNull() & a.code.like('$prefix%'));
      final siblings = await query.get();
      return '$prefix${siblings.length + 1}';
    } else {
      // إذا كان حساباً تابعاً
      final parent = await (select(accounts)..where((a) => a.id.equals(parentId))).getSingle();
      final siblings = await getSubAccounts(parentId);
      
      final nextNumber = (siblings.length + 1).toString().padLeft(2, '0');
      return '${parent.code}$nextNumber';
    }
  }

  Future<void> updateBalances(int accountId, double amount, bool isDebit) async {
    final account = await (select(accounts)..where((a) => a.id.equals(accountId))).getSingle();
    if (isDebit) {
      await (update(accounts)..where((a) => a.id.equals(accountId)))
          .write(AccountsCompanion(debitBalance: Value(account.debitBalance + amount)));
    } else {
      await (update(accounts)..where((a) => a.id.equals(accountId)))
          .write(AccountsCompanion(creditBalance: Value(account.creditBalance + amount)));
    }
    
    if (account.parentId != null) {
      await updateBalances(account.parentId!, amount, isDebit);
    }
  }

  Future<void> initDefaultAccounts() async {
    final existing = await select(accounts).get();
    if (existing.isNotEmpty) return;

    await transaction(() async {
      final assetsId = await insertAccount(const AccountsCompanion(
        code: Value('1'), name: Value('الأصول'), type: Value('Assets'), isGroup: Value(true)));
      
      final currentAssetsId = await insertAccount(AccountsCompanion(
        code: Value('11'), name: Value('الأصول المتداولة'), parentId: Value(assetsId), type: Value('Assets'), isGroup: Value(true)));
      
      await insertAccount(AccountsCompanion(
        code: Value('1101'), name: Value('الصندوق الرئيسي'), parentId: Value(currentAssetsId), type: Value('Assets'), isGroup: Value(false)));
      
      await insertAccount(AccountsCompanion(
        code: Value('1102'), name: Value('المخزون'), parentId: Value(currentAssetsId), type: Value('Assets'), isGroup: Value(false)));

      await insertAccount(AccountsCompanion(
        code: Value('1103'), name: Value('ذمم العملاء'), parentId: Value(currentAssetsId), type: Value('Assets'), isGroup: Value(false)));

      final liabilitiesId = await insertAccount(const AccountsCompanion(
        code: Value('2'), name: Value('الخصوم'), type: Value('Liabilities'), isGroup: Value(true)));
      
      await insertAccount(AccountsCompanion(
        code: Value('2101'), name: Value('ذمم الموردين'), parentId: Value(liabilitiesId), type: Value('Liabilities'), isGroup: Value(false)));

      final equityId = await insertAccount(const AccountsCompanion(
        code: Value('3'), name: Value('حقوق الملكية'), type: Value('Equity'), isGroup: Value(true)));
      
      await insertAccount(AccountsCompanion(
        code: Value('3101'), name: Value('رأس المال'), parentId: Value(equityId), type: Value('Equity'), isGroup: Value(false)));

      final revenueId = await insertAccount(const AccountsCompanion(
        code: Value('4'), name: Value('الإيرادات'), type: Value('Revenue'), isGroup: Value(true)));
      
      await insertAccount(AccountsCompanion(
        code: Value('4101'), name: Value('المبيعات'), parentId: Value(revenueId), type: Value('Revenue'), isGroup: Value(false)));

      final expensesId = await insertAccount(const AccountsCompanion(
        code: Value('5'), name: Value('المصروفات'), type: Value('Expenses'), isGroup: Value(true)));
      
      await insertAccount(AccountsCompanion(
        code: Value('5101'), name: Value('تكلفة البضاعة المباعة'), parentId: Value(expensesId), type: Value('Expenses'), isGroup: Value(false)));
      
      await insertAccount(AccountsCompanion(
        code: Value('5102'), name: Value('مصاريف عامة'), parentId: Value(expensesId), type: Value('Expenses'), isGroup: Value(false)));
    });
  }
}
