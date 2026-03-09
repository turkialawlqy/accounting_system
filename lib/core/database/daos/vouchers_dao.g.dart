// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vouchers_dao.dart';

// ignore_for_file: type=lint
mixin _$VouchersDaoMixin on DatabaseAccessor<AppDatabase> {
  $AccountsTable get accounts => attachedDatabase.accounts;
  $FiscalYearsTable get fiscalYears => attachedDatabase.fiscalYears;
  $RolesTable get roles => attachedDatabase.roles;
  $UsersTable get users => attachedDatabase.users;
  $VouchersTable get vouchers => attachedDatabase.vouchers;
  VouchersDaoManager get managers => VouchersDaoManager(this);
}

class VouchersDaoManager {
  final _$VouchersDaoMixin _db;
  VouchersDaoManager(this._db);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db.attachedDatabase, _db.accounts);
  $$FiscalYearsTableTableManager get fiscalYears =>
      $$FiscalYearsTableTableManager(_db.attachedDatabase, _db.fiscalYears);
  $$RolesTableTableManager get roles =>
      $$RolesTableTableManager(_db.attachedDatabase, _db.roles);
  $$UsersTableTableManager get users =>
      $$UsersTableTableManager(_db.attachedDatabase, _db.users);
  $$VouchersTableTableManager get vouchers =>
      $$VouchersTableTableManager(_db.attachedDatabase, _db.vouchers);
}
