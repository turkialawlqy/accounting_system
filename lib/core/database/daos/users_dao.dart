import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables.dart';

part 'users_dao.g.dart';

@DriftAccessor(tables: [Users])
class UsersDao extends DatabaseAccessor<AppDatabase> with _$UsersDaoMixin {
  UsersDao(super.db);

  Future<User?> login(String username, String password) =>
      (select(users)..where((u) => u.username.equals(username) & u.password.equals(password))).getSingleOrNull();

  Future<int> insertUser(UsersCompanion user) => into(users).insert(user);

  Future<List<User>> getAllUsers() => select(users).get();

  Future<void> initDefaultAdmin() async {
    final existing = await select(users).get();
    if (existing.isNotEmpty) return;

    // جلب معرف دور المدير من جدول الأدوار
    final adminRole = await (select(db.roles)..where((r) => r.name.equals('مدير النظام'))).getSingleOrNull();

    await insertUser(UsersCompanion(
      username: const Value('admin'),
      password: const Value('admin123'),
      role: const Value('admin'),
      roleId: Value(adminRole?.id), // ربط المستخدم بالدور الجديد
    ));
  }
}
