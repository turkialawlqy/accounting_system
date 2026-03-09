import '../database/app_database.dart';
import '../database/daos/users_dao.dart';
import 'package:drift/drift.dart';

class UsersRepository {
  final UsersDao _usersDao;

  UsersRepository(this._usersDao);

  Future<List<User>> getAllUsers() => _usersDao.getAllUsers();

  Future<int> addUser(UsersCompanion user) => _usersDao.insertUser(user);

  // يمكن إضافة دوال لتعديل أو حذف المستخدمين هنا لاحقاً
}
