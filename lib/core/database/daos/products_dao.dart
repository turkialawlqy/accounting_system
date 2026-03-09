import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables.dart';

part 'products_dao.g.dart';

@DriftAccessor(tables: [Categories, Products, Units, ProductUnits])
class ProductsDao extends DatabaseAccessor<AppDatabase> with _$ProductsDaoMixin {
  ProductsDao(super.db);

  // --- Categories ---
  Future<List<Category>> getAllCategories() => select(categories).get();
  Future<int> insertCategory(CategoriesCompanion category) => into(categories).insert(category);

  // --- Units ---
  Future<List<Unit>> getAllUnits() => select(units).get();
  Future<int> insertUnit(UnitsCompanion unit) => into(units).insert(unit);
  Future<bool> updateUnit(UnitsCompanion unit) => update(units).replace(unit);
  Future<int> deleteUnit(int id) => (delete(units)..where((u) => u.id.equals(id))).go();
  Future<Unit?> getUnitById(int id) => (select(units)..where((u) => u.id.equals(id))).getSingleOrNull();

  // --- Product Units ---
  Future<int> insertProductUnit(ProductUnitsCompanion productUnit) => into(productUnits).insert(productUnit);
  Future<List<ProductUnit>> getProductUnits(int productId) => 
      (select(productUnits)..where((pu) => pu.productId.equals(productId))).get();
  
  Future<List<TypedResult>> getProductUnitsWithNames(int productId) {
    final query = select(productUnits).join([
      innerJoin(units, units.id.equalsExp(productUnits.unitId)),
    ]);
    query.where(productUnits.productId.equals(productId));
    return query.get();
  }

  // --- Products ---
  Future<List<Product>> getAllProducts() => select(products).get();
  
  Future<List<Product>> getSaleableProducts() => 
      (select(products)..where((p) => p.canBeSold.equals(true))).get();

  Stream<List<Product>> watchAllProducts() => select(products).watch();

  Future<Product?> getProductById(int id) =>
      (select(products)..where((p) => p.id.equals(id))).getSingleOrNull();
      
  Future<Product?> getProductByBarcode(String barcode) async {
    // البحث في المنتجات بالوحدة الأساسية
    final product = await (select(products)..where((p) => p.barcode.equals(barcode))).getSingleOrNull();
    if (product != null) return product;

    // البحث في وحدات المنتجات
    final productUnit = await (select(productUnits)..where((pu) => pu.barcode.equals(barcode))).getSingleOrNull();
    if (productUnit != null) {
      return getProductById(productUnit.productId);
    }
    return null;
  }

  Future<int> insertProduct(ProductsCompanion product) => into(products).insert(product);
  Future<bool> updateProduct(ProductsCompanion product) => update(products).replace(product);
  Future<int> deleteProduct(int id) => (delete(products)..where((p) => p.id.equals(id))).go();

  Future<List<Product>> getLowStockProducts() async {
    final all = await getAllProducts();
    return all.where((p) => p.stock <= p.minStock).toList();
  }

  // تحديث المخزون دائماً بالوحدة الأساسية
  Future<void> updateProductStock(int id, double quantityInBaseUnit) async {
    final product = await getProductById(id);
    if (product != null) {
      final newStock = product.stock + quantityInBaseUnit;
      await (update(products)..where((p) => p.id.equals(id)))
          .write(ProductsCompanion(stock: Value(newStock)));
    }
  }
}
