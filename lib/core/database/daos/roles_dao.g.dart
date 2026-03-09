// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'roles_dao.dart';

// ignore_for_file: type=lint
mixin _$RolesDaoMixin on DatabaseAccessor<AppDatabase> {
  $RolesTable get roles => attachedDatabase.roles;
  $RolePermissionsTable get rolePermissions => attachedDatabase.rolePermissions;
  RolesDaoManager get managers => RolesDaoManager(this);
}

class RolesDaoManager {
  final _$RolesDaoMixin _db;
  RolesDaoManager(this._db);
  $$RolesTableTableManager get roles =>
      $$RolesTableTableManager(_db.attachedDatabase, _db.roles);
  $$RolePermissionsTableTableManager get rolePermissions =>
      $$RolePermissionsTableTableManager(
        _db.attachedDatabase,
        _db.rolePermissions,
      );
}
