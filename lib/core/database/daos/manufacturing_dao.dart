import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables.dart';

part 'manufacturing_dao.g.dart';

@DriftAccessor(tables: [Boms, BomItems, ProductionOrders, Products, Units, ProductUnits, JournalEntries, JournalEntryItems])
class ManufacturingDao extends DatabaseAccessor<AppDatabase> with _$ManufacturingDaoMixin {
  ManufacturingDao(AppDatabase db) : super(db);

  // --- BOM Operations ---
  Future<int> createBom(BomsCompanion bom, List<BomItemsCompanion> items) async {
    return transaction(() async {
      final bomId = await into(boms).insert(bom);
      for (var item in items) {
        await into(bomItems).insert(item.copyWith(bomId: Value(bomId)));
      }
      return bomId;
    });
  }

  Future<void> updateBom(BomsCompanion bom, List<BomItemsCompanion> items) async {
    return transaction(() async {
      await (update(boms)..where((t) => t.id.equals(bom.id.value))).write(bom);
      await (delete(bomItems)..where((t) => t.bomId.equals(bom.id.value))).go();
      for (var item in items) {
        await into(bomItems).insert(item.copyWith(bomId: bom.id));
      }
    });
  }

  Future<void> deleteBom(int bomId) async {
    return transaction(() async {
      await (delete(bomItems)..where((t) => t.bomId.equals(bomId))).go();
      await (delete(boms)..where((t) => t.id.equals(bomId))).go();
    });
  }

  Stream<List<Bom>> watchAllBoms() => select(boms).watch();
  
  Future<List<TypedResult>> getBomWithProducts(int bomId) {
    final query = select(boms).join([
      innerJoin(products, products.id.equalsExp(boms.productId)),
    ])..where(boms.id.equals(bomId));
    return query.get();
  }

  Future<List<BomItem>> getBomItemsOnly(int bomId) {
    return (select(bomItems)..where((t) => t.bomId.equals(bomId))).get();
  }

  Future<List<TypedResult>> getBomItems(int bomId) {
    final query = select(bomItems).join([
      innerJoin(products, products.id.equalsExp(bomItems.materialId)),
      leftOuterJoin(units, units.id.equalsExp(bomItems.unitId)),
    ])..where(bomItems.bomId.equals(bomId));
    return query.get();
  }

  // --- Production Order Operations ---
  Future<int> createProductionOrder(ProductionOrdersCompanion order) async {
    return into(productionOrders).insert(order);
  }

  Future<void> deleteProductionOrder(int orderId) async {
    await (delete(productionOrders)..where((t) => t.id.equals(orderId))).go();
  }

  Stream<List<ProductionOrder>> watchProductionOrders() {
    return (select(productionOrders)
          ..orderBy([(t) => OrderingTerm(expression: t.date, mode: OrderingMode.desc)]))
        .watch();
  }

  Future<void> updateProductionStatus(int orderId, String status) async {
    await (update(productionOrders)..where((t) => t.id.equals(orderId)))
        .write(ProductionOrdersCompanion(status: Value(status)));
  }

  // تنفيذ عملية التصنيع (إكمال جزئي أو كلي للأمر)
  Future<void> completeProductionOrder(int orderId, int fiscalYearId, int userId, {double? producedQty}) async {
    await transaction(() async {
      final order = await (select(productionOrders)..where((t) => t.id.equals(orderId))).getSingle();
      if (order.status == 'completed') return;

      // الكمية المتبقية للإنتاج
      final remainingToProduce = order.quantityToProduce - order.quantityProduced;
      // الكمية المراد إنتاجها الآن
      final qtyToProcessNow = producedQty ?? remainingToProduce;
      
      if (qtyToProcessNow <= 0) return;

      final items = await (select(bomItems)..where((t) => t.bomId.equals(order.bomId))).get();
      
      double incrementalCost = 0;

      // 1. جلب معامل تحويل المنتج النهائي (إذا كانت وحدة الإنتاج ليست الأساسية)
      double finishedProductConversionFactor = 1.0;
      if (order.unitId != null) {
        final productUnit = await (select(productUnits)
          ..where((pu) => pu.productId.equals(order.productId) & pu.unitId.equals(order.unitId!))).getSingleOrNull();
        finishedProductConversionFactor = productUnit?.conversionFactor ?? 1.0;
      }
      
      final qtyToProduceInBaseUnit = qtyToProcessNow * finishedProductConversionFactor;

      // 2. خصم المواد الخام (بناءً على الكمية التي يتم إنتاجها الآن)
      for (var item in items) {
        final product = await (select(products)..where((t) => t.id.equals(item.materialId))).getSingle();
        
        double materialConversionFactor = 1.0;
        if (item.unitId != null) {
          final pUnit = await (select(productUnits)
            ..where((pu) => pu.productId.equals(item.materialId) & pu.unitId.equals(item.unitId!))).getSingleOrNull();
          materialConversionFactor = pUnit?.conversionFactor ?? 1.0;
        }

        final requiredQtyInBaseUnit = (item.quantity * qtyToProcessNow) * materialConversionFactor;
        
        incrementalCost += (product.averageCost * requiredQtyInBaseUnit);

        await (update(products)..where((t) => t.id.equals(item.materialId)))
            .write(ProductsCompanion(
          stock: Value(product.stock - requiredQtyInBaseUnit),
        ));
      }

      // 3. إضافة المنتج النهائي وتحديث التكلفة
      final finishedProduct = await (select(products)..where((t) => t.id.equals(order.productId))).getSingle();
      final newStock = finishedProduct.stock + qtyToProduceInBaseUnit;
      
      double newAverageCost = finishedProduct.averageCost;
      if (newStock > 0) {
        newAverageCost = ((finishedProduct.stock * finishedProduct.averageCost) + incrementalCost) / newStock;
      }

      await (update(products)..where((t) => t.id.equals(order.productId)))
          .write(ProductsCompanion(
        stock: Value(newStock),
        averageCost: Value(newAverageCost),
      ));

      // 4. تحديث حالة الطلب والكمية المنتجة
      final totalProducedSoFar = order.quantityProduced + qtyToProcessNow;
      final isNowCompleted = totalProducedSoFar >= order.quantityToProduce;

      await (update(productionOrders)..where((t) => t.id.equals(orderId)))
          .write(ProductionOrdersCompanion(
        status: Value(isNowCompleted ? 'completed' : 'pending'),
        quantityProduced: Value(totalProducedSoFar),
        totalCost: Value(order.totalCost + incrementalCost),
      ));
    });
  }
}
