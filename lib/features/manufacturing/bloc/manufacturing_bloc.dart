import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';
import '../../../core/repositories/manufacturing_repository.dart';

// ── Events ──
abstract class ManufacturingEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadManufacturingData extends ManufacturingEvent {}

class CreateBom extends ManufacturingEvent {
  final String name;
  final int productId;
  final List<BomItemsCompanion> items;
  CreateBom({required this.name, required this.productId, required this.items});
}

class UpdateBom extends ManufacturingEvent {
  final int id;
  final String name;
  final int productId;
  final List<BomItemsCompanion> items;
  UpdateBom({required this.id, required this.name, required this.productId, required this.items});
}

class DeleteBom extends ManufacturingEvent {
  final int id;
  DeleteBom(this.id);
}

class CreateProductionOrder extends ManufacturingEvent {
  final int bomId;
  final int productId;
  final double quantity;
  final int? unitId;
  CreateProductionOrder({required this.bomId, required this.productId, required this.quantity, this.unitId});
}

class DeleteProductionOrder extends ManufacturingEvent {
  final int id;
  DeleteProductionOrder(this.id);
}

class CompleteProductionOrder extends ManufacturingEvent {
  final int orderId;
  final double? producedQty;
  CompleteProductionOrder(this.orderId, {this.producedQty});
  @override
  List<Object?> get props => [orderId, producedQty];
}

// ── States ──
abstract class ManufacturingState extends Equatable {
  @override
  List<Object?> get props => [];
}

class ManufacturingInitial extends ManufacturingState {}
class ManufacturingLoading extends ManufacturingState {}

class ManufacturingLoaded extends ManufacturingState {
  final List<Bom> boms;
  final List<ProductionOrder> orders;
  ManufacturingLoaded({required this.boms, required this.orders});
  @override
  List<Object?> get props => [boms, orders];
}

class ManufacturingError extends ManufacturingState {
  final String message;
  ManufacturingError(this.message);
}

class ManufacturingSuccess extends ManufacturingState {
  final String message;
  ManufacturingSuccess(this.message);
}

// ── BLoC ──
class ManufacturingBloc extends Bloc<ManufacturingEvent, ManufacturingState> {
  final ManufacturingRepository repository;
  StreamSubscription? _bomsSub;
  StreamSubscription? _ordersSub;

  List<Bom> _currentBoms = [];
  List<ProductionOrder> _currentOrders = [];

  ManufacturingBloc(this.repository) : super(ManufacturingInitial()) {
    on<LoadManufacturingData>(_onLoad);
    on<CreateBom>(_onCreateBom);
    on<UpdateBom>(_onUpdateBom);
    on<DeleteBom>(_onDeleteBom);
    on<CreateProductionOrder>(_onCreateOrder);
    on<DeleteProductionOrder>(_onDeleteOrder);
    on<CompleteProductionOrder>(_onCompleteOrder);
    on<_DataUpdated>(_onUpdated);
  }

  void _onLoad(LoadManufacturingData event, Emitter<ManufacturingState> emit) {
    emit(ManufacturingLoading());
    _bomsSub?.cancel();
    _ordersSub?.cancel();

    _bomsSub = repository.watchAllBoms().listen((boms) {
      _currentBoms = boms;
      add(_DataUpdated());
    });

    _ordersSub = repository.watchProductionOrders().listen((orders) {
      _currentOrders = orders;
      add(_DataUpdated());
    });
  }

  void _onUpdated(_DataUpdated event, Emitter<ManufacturingState> emit) {
    emit(ManufacturingLoaded(boms: _currentBoms, orders: _currentOrders));
  }

  Future<void> _onCreateBom(CreateBom event, Emitter<ManufacturingState> emit) async {
    try {
      await repository.createBom(
        BomsCompanion(
          name: Value(event.name),
          productId: Value(event.productId),
        ),
        event.items,
      );
      emit(ManufacturingSuccess('تم حفظ التركيبة بنجاح'));
    } catch (e) {
      emit(ManufacturingError(e.toString()));
    }
  }

  Future<void> _onUpdateBom(UpdateBom event, Emitter<ManufacturingState> emit) async {
    try {
      await repository.updateBom(
        BomsCompanion(
          id: Value(event.id),
          name: Value(event.name),
          productId: Value(event.productId),
        ),
        event.items,
      );
      emit(ManufacturingSuccess('تم تحديث التركيبة بنجاح'));
    } catch (e) {
      emit(ManufacturingError(e.toString()));
    }
  }

  Future<void> _onDeleteBom(DeleteBom event, Emitter<ManufacturingState> emit) async {
    try {
      await repository.deleteBom(event.id);
      emit(ManufacturingSuccess('تم حذف التركيبة بنجاح'));
    } catch (e) {
      emit(ManufacturingError(e.toString()));
    }
  }

  Future<void> _onCreateOrder(CreateProductionOrder event, Emitter<ManufacturingState> emit) async {
    try {
      final orderNumber = 'PROD-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
      await repository.createProductionOrder(ProductionOrdersCompanion(
        orderNumber: Value(orderNumber),
        bomId: Value(event.bomId),
        productId: Value(event.productId),
        quantityToProduce: Value(event.quantity),
        unitId: Value(event.unitId),
        status: const Value('pending'),
      ));
      emit(ManufacturingSuccess('تم إنشاء أمر الإنتاج رقم $orderNumber'));
    } catch (e) {
      emit(ManufacturingError(e.toString()));
    }
  }

  Future<void> _onDeleteOrder(DeleteProductionOrder event, Emitter<ManufacturingState> emit) async {
    try {
      await repository.deleteProductionOrder(event.id);
      emit(ManufacturingSuccess('تم حذف أمر الإنتاج بنجاح'));
    } catch (e) {
      emit(ManufacturingError(e.toString()));
    }
  }

  Future<void> _onCompleteOrder(CompleteProductionOrder event, Emitter<ManufacturingState> emit) async {
    try {
      await repository.completeOrder(event.orderId, 1, 1, producedQty: event.producedQty);
      emit(ManufacturingSuccess('تم تحديث عملية الإنتاج والمخزون'));
    } catch (e) {
      emit(ManufacturingError(e.toString()));
    }
  }

  @override
  Future<void> close() {
    _bomsSub?.cancel();
    _ordersSub?.cancel();
    return super.close();
  }
}

class _DataUpdated extends ManufacturingEvent {}
