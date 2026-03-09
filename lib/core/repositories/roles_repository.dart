import '../database/app_database.dart';
import '../database/daos/roles_dao.dart';
import 'package:drift/drift.dart';

class RolesRepository {
  final RolesDao _rolesDao;

  RolesRepository(this._rolesDao);

  Future<List<Role>> getAllRoles() => _rolesDao.getAllRoles();

  Future<int> addRole(RolesCompanion role) => _rolesDao.insertRole(role);

  Future<void> updatePermissions(int roleId, Map<String, bool> permissions) =>
      _rolesDao.updatePermissions(roleId, permissions);

  Future<List<RolePermission>> getRolePermissions(int roleId) =>
      _rolesDao.getRolePermissions(roleId);
}
