import '../database/app_database.dart';
import '../database/daos/accounts_dao.dart';
import 'package:drift/drift.dart';

class AccountsRepository {
  final AccountsDao _accountsDao;

  AccountsRepository(this._accountsDao);

  Future<List<Account>> getAllAccounts() => _accountsDao.getAllAccounts();

  Future<Account?> getAccountByCode(String code) => _accountsDao.getAccountByCode(code);

  Future<int> addAccount(AccountsCompanion account) => _accountsDao.insertAccount(account);

  Future<bool> updateAccount(AccountsCompanion account) => _accountsDao.updateAccount(account);

  Future<int> deleteAccount(int id) => _accountsDao.deleteAccount(id);

  Future<List<Account>> getSubAccounts(int parentId) => _accountsDao.getSubAccounts(parentId);
}
