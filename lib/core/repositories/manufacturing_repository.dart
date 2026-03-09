import 'package:drift/drift.dart';
import '../database/app_database.dart';
import '../database/daos/manufacturing_dao.dart';

class ManufacturingRepository {
  final ManufacturingDao _manufacturingDao;

  ManufacturingRepository(this._manufacturingDao);

  // BOMs
  Future<int> createBom(BomsCompanion bom, List<BomItemsCompanion> items) => 
      _manufacturingDao.createBom(bom, items);

  Future<void> updateBom(BomsCompanion bom, List<BomItemsCompanion> items) => 
      _manufacturingDao.updateBom(bom, items);

  Future<void> deleteBom(int bomId) => _manufacturingDao.deleteBom(bomId);

  Stream<List<Bom>> watchAllBoms() => _manufacturingDao.watchAllBoms();

  Future<List<TypedResult>> getBomWithProducts(int bomId) => 
      _manufacturingDao.getBomWithProducts(bomId);

  Future<List<TypedResult>> getBomItems(int bomId) => 
      _manufacturingDao.getBomItems(bomId);

  Future<List<BomItem>> getBomItemsOnly(int bomId) => 
      _manufacturingDao.getBomItemsOnly(bomId);

  // Production Orders
  Future<int> createProductionOrder(ProductionOrdersCompanion order) => 
      _manufacturingDao.createProductionOrder(order);

  Future<void> deleteProductionOrder(int orderId) => 
      _manufacturingDao.deleteProductionOrder(orderId);

  Stream<List<ProductionOrder>> watchProductionOrders() => 
      _manufacturingDao.watchProductionOrders();

  Future<void> updateProductionStatus(int orderId, String status) => 
      _manufacturingDao.updateProductionStatus(orderId, status);

  Future<void> completeOrder(int orderId, int fiscalYearId, int userId, {double? producedQty}) => 
      _manufacturingDao.completeProductionOrder(orderId, fiscalYearId, userId, producedQty: producedQty);
}
