import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables.dart';

part 'roles_dao.g.dart';

@DriftAccessor(tables: [Roles, RolePermissions])
class RolesDao extends DatabaseAccessor<AppDatabase> with _$RolesDaoMixin {
  RolesDao(super.db);

  Future<List<Role>> getAllRoles() => select(roles).get();

  Future<int> insertRole(RolesCompanion role) => into(roles).insert(role);

  Future<void> updatePermissions(int roleId, Map<String, bool> permissions) async {
    await transaction(() async {
      await (delete(rolePermissions)..where((t) => t.roleId.equals(roleId))).go();
      for (var entry in permissions.entries) {
        await into(rolePermissions).insert(RolePermissionsCompanion(
          roleId: Value(roleId),
          permissionKey: Value(entry.key),
          isAllowed: Value(entry.value),
        ));
      }
    });
  }

  Future<List<RolePermission>> getRolePermissions(int roleId) =>
      (select(rolePermissions)..where((t) => t.roleId.equals(roleId))).get();

  Future<bool> hasPermission(int roleId, String key) async {
    final p = await (select(rolePermissions)
          ..where((t) => t.roleId.equals(roleId) & t.permissionKey.equals(key)))
        .getSingleOrNull();
    return p?.isAllowed ?? false;
  }

  Future<void> initDefaultRoles() async {
    final existing = await select(roles).get();
    if (existing.isNotEmpty) return;

    await transaction(() async {
      // 1. Admin Role
      final adminId = await insertRole(const RolesCompanion(
        name: Value('مدير النظام'),
        description: Value('كامل الصلاحيات'),
        isSystem: Value(true),
      ));
      
      // All permissions for admin
      final adminPerms = ['view_all_sales', 'view_all_reports', 'manage_users', 'manage_settings', 'manage_accounts'];
      for (var p in adminPerms) {
        await into(rolePermissions).insert(RolePermissionsCompanion(roleId: Value(adminId), permissionKey: Value(p), isAllowed: const Value(true)));
      }

      // 2. Vendor Role
      final vendorId = await insertRole(const RolesCompanion(
        name: Value('بائع'),
        description: Value('مبيعات ومشتريات خاصة فقط'),
        isSystem: Value(true),
      ));
      
      // Limited permissions for vendor
      await into(rolePermissions).insert(RolePermissionsCompanion(roleId: Value(vendorId), permissionKey: Value('view_all_sales'), isAllowed: const Value(false)));
      await into(rolePermissions).insert(RolePermissionsCompanion(roleId: Value(vendorId), permissionKey: Value('view_all_reports'), isAllowed: const Value(false)));
    });
  }
}
