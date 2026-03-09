import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables.dart';

part 'suppliers_dao.g.dart';

@DriftAccessor(tables: [Suppliers])
class SuppliersDao extends DatabaseAccessor<AppDatabase> with _$SuppliersDaoMixin {
  SuppliersDao(AppDatabase db) : super(db);

  Future<List<Supplier>> getAllSuppliers() => select(suppliers).get();

  Stream<List<Supplier>> watchAllSuppliers() => select(suppliers).watch();

  Future<Supplier?> getSupplierById(int id) =>
      (select(suppliers)..where((s) => s.id.equals(id))).getSingleOrNull();

  Future<int> insertSupplier(SuppliersCompanion supplier) =>
      into(suppliers).insert(supplier);

  Future<bool> updateSupplier(SuppliersCompanion supplier) =>
      update(suppliers).replace(supplier);

  Future<int> deleteSupplier(int id) =>
      (delete(suppliers)..where((s) => s.id.equals(id))).go();

  Future<void> updateSupplierBalance(int id, double amount) async {
    final supplier = await getSupplierById(id);
    if (supplier != null) {
      final newBalance = supplier.balance + amount;
      await (update(suppliers)..where((s) => s.id.equals(id)))
          .write(SuppliersCompanion(balance: Value(newBalance)));
    }
  }
}
