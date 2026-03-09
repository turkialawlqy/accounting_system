import '../database/app_database.dart';
import '../database/daos/products_dao.dart';
import '../error/failures.dart';
import 'package:drift/drift.dart';

class ProductsRepository {
  final ProductsDao _productsDao;

  ProductsRepository(this._productsDao);

  // --- Categories ---
  Future<List<Category>> getAllCategories() => _productsDao.getAllCategories();
  Future<int> addCategory(CategoriesCompanion category) {
    if (category.name.value.isEmpty) throw ValidationFailure('اسم الفئة لا يمكن أن يكون فارغاً');
    return _productsDao.insertCategory(category);
  }

  // --- Units ---
  Future<List<Unit>> getAllUnits() => _productsDao.getAllUnits();
  Future<int> addUnit(UnitsCompanion unit) {
    if (unit.name.value.isEmpty) throw ValidationFailure('اسم الوحدة لا يمكن أن يكون فارغاً');
    return _productsDao.insertUnit(unit);
  }
  Future<bool> updateUnit(UnitsCompanion unit) {
    if (unit.name.value.isEmpty) throw ValidationFailure('اسم الوحدة لا يمكن أن يكون فارغاً');
    return _productsDao.updateUnit(unit);
  }
  Future<int> deleteUnit(int id) => _productsDao.deleteUnit(id);
  Future<Unit?> getUnitById(int id) => _productsDao.getUnitById(id);

  // --- Product Units ---
  Future<int> addProductUnit(ProductUnitsCompanion productUnit) {
    if (productUnit.conversionFactor.value <= 0) {
      throw ValidationFailure('معامل التحويل يجب أن يكون أكبر من الصفر');
    }
    return _productsDao.insertProductUnit(productUnit);
  }
  
  Future<List<ProductUnit>> getProductUnits(int productId) => 
      _productsDao.getProductUnits(productId);

  Future<List<TypedResult>> getProductUnitsWithNames(int productId) =>
      _productsDao.getProductUnitsWithNames(productId);

  // --- Products ---
  Future<List<Product>> getAllProducts() => _productsDao.getAllProducts();
  
  Future<List<Product>> getSaleableProducts() => _productsDao.getSaleableProducts();

  Stream<List<Product>> watchAllProducts() => _productsDao.watchAllProducts();
  Future<Product?> getProductById(int id) => _productsDao.getProductById(id);
  Future<Product?> getProductByBarcode(String barcode) => _productsDao.getProductByBarcode(barcode);

  Future<int> addProduct(ProductsCompanion product) async {
    _validateProduct(product);
    return await _productsDao.insertProduct(product);
  }

  Future<bool> updateProduct(ProductsCompanion product) async {
    _validateProduct(product);
    return await _productsDao.updateProduct(product);
  }

  Future<int> deleteProduct(int id) => _productsDao.deleteProduct(id);
  Future<List<Product>> getLowStockProducts() => _productsDao.getLowStockProducts();
  Future<void> updateStock(int id, double quantityInBaseUnit) => 
      _productsDao.updateProductStock(id, quantityInBaseUnit);

  void _validateProduct(ProductsCompanion product) {
    if (product.name.value.isEmpty) throw ValidationFailure('اسم المنتج لا يمكن أن يكون فارغاً');
    if (product.purchasePrice.value < 0) throw ValidationFailure('سعر الشراء لا يمكن أن يكون سالباً');
    if (product.salePrice.value < 0) throw ValidationFailure('سعر البيع لا يمكن أن يكون سالباً');
  }
}
