import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';
import '../../../core/repositories/products_repository.dart';
import '../../../core/error/failures.dart';

// ── Events ──
abstract class InventoryEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadProducts extends InventoryEvent {}

class AddProduct extends InventoryEvent {
  final String name;
  final String? barcode;
  final int? baseUnitId;
  final int? categoryId;
  final double purchasePrice;
  final double salePrice;
  final double stock;
  final double minStock;
  final bool canBeSold;
  final bool canBePurchased;
  final bool isRawMaterial;
  final bool isFinishedGood;
  final List<ProductUnitsCompanion> units;

  AddProduct({
    required this.name,
    this.barcode,
    this.baseUnitId,
    this.categoryId,
    required this.purchasePrice,
    required this.salePrice,
    this.stock = 0,
    this.minStock = 0,
    this.canBeSold = true,
    this.canBePurchased = true,
    this.isRawMaterial = false,
    this.isFinishedGood = false,
    this.units = const [],
  });
  @override
  List<Object?> get props => [name, barcode, units];
}

class UpdateProduct extends InventoryEvent {
  final Product product;
  final List<ProductUnitsCompanion> units;
  UpdateProduct(this.product, {this.units = const []});
  @override
  List<Object?> get props => [product, units];
}

class DeleteProduct extends InventoryEvent {
  final int id;
  DeleteProduct(this.id);
  @override
  List<Object?> get props => [id];
}

class SearchProducts extends InventoryEvent {
  final String query;
  SearchProducts(this.query);
  @override
  List<Object?> get props => [query];
}

class LoadUnits extends InventoryEvent {}

class AddUnit extends InventoryEvent {
  final String name;
  final String? code;
  AddUnit({required this.name, this.code});
}

class UpdateUnit extends InventoryEvent {
  final Unit unit;
  UpdateUnit(this.unit);
}

class DeleteUnit extends InventoryEvent {
  final int id;
  DeleteUnit(this.id);
}

// ── States ──
abstract class InventoryState extends Equatable {
  @override
  List<Object?> get props => [];
}

class InventoryInitial extends InventoryState {}
class InventoryLoading extends InventoryState {}

class InventoryLoaded extends InventoryState {
  final List<Product> products;
  final List<Product> filtered;
  final List<Product> lowStock;
  final List<Unit> units;
  
  InventoryLoaded({
    required this.products,
    List<Product>? filtered,
    this.lowStock = const [],
    this.units = const [],
  }) : filtered = filtered ?? products;
  
  @override
  List<Object?> get props => [products, filtered, lowStock, units];

  InventoryLoaded copyWith({
    List<Product>? products,
    List<Product>? filtered,
    List<Product>? lowStock,
    List<Unit>? units,
  }) {
    return InventoryLoaded(
      products: products ?? this.products,
      filtered: filtered ?? this.filtered,
      lowStock: lowStock ?? this.lowStock,
      units: units ?? this.units,
    );
  }
}

class InventoryError extends InventoryState {
  final String message;
  InventoryError(this.message);
  @override
  List<Object?> get props => [message];
}

// ── BLoC ──
class InventoryBloc extends Bloc<InventoryEvent, InventoryState> {
  final ProductsRepository repository;
  StreamSubscription? _subscription;

  InventoryBloc(this.repository) : super(InventoryInitial()) {
    on<LoadProducts>(_onLoad);
    on<AddProduct>(_onAdd);
    on<UpdateProduct>(_onUpdate);
    on<DeleteProduct>(_onDelete);
    on<SearchProducts>(_onSearch);
    on<LoadUnits>(_onLoadUnits);
    on<AddUnit>(_onAddUnit);
    on<UpdateUnit>(_onUpdateUnit);
    on<DeleteUnit>(_onDeleteUnit);
    on<_InventoryUpdated>(_onUpdated);
  }

  void _onLoad(LoadProducts event, Emitter<InventoryState> emit) {
    emit(InventoryLoading());
    _subscription?.cancel();
    _subscription = repository.watchAllProducts().listen((products) {
      add(_InventoryUpdated(products));
    });
  }

  Future<void> _onUpdated(_InventoryUpdated event, Emitter<InventoryState> emit) async {
    final lowStock = event.products.where((p) => p.stock <= p.minStock).toList();
    final units = await repository.getAllUnits();
    emit(InventoryLoaded(products: event.products, lowStock: lowStock, units: units));
  }

  Future<void> _onLoadUnits(LoadUnits event, Emitter<InventoryState> emit) async {
    try {
      final units = await repository.getAllUnits();
      if (state is InventoryLoaded) {
        emit((state as InventoryLoaded).copyWith(units: units));
      } else {
         emit(InventoryLoaded(products: const [], units: units));
      }
    } catch (e) {
      emit(InventoryError(e.toString()));
    }
  }

  Future<void> _onAddUnit(AddUnit event, Emitter<InventoryState> emit) async {
    try {
      await repository.addUnit(UnitsCompanion(
        name: Value(event.name),
        code: Value(event.code),
      ));
      add(LoadUnits());
    } catch (e) {
      emit(InventoryError(e.toString()));
    }
  }

  Future<void> _onUpdateUnit(UpdateUnit event, Emitter<InventoryState> emit) async {
    try {
      await repository.updateUnit(UnitsCompanion(
        id: Value(event.unit.id),
        name: Value(event.unit.name),
        code: Value(event.unit.code),
      ));
      add(LoadUnits());
    } catch (e) {
      emit(InventoryError(e.toString()));
    }
  }

  Future<void> _onDeleteUnit(DeleteUnit event, Emitter<InventoryState> emit) async {
    try {
      await repository.deleteUnit(event.id);
      add(LoadUnits());
    } catch (e) {
      emit(InventoryError(e.toString()));
    }
  }

  Future<void> _onAdd(AddProduct event, Emitter<InventoryState> emit) async {
    try {
      final productId = await repository.addProduct(ProductsCompanion(
        name: Value(event.name),
        barcode: Value(event.barcode),
        baseUnitId: Value(event.baseUnitId),
        categoryId: Value(event.categoryId),
        purchasePrice: Value(event.purchasePrice),
        salePrice: Value(event.salePrice),
        stock: Value(event.stock),
        minStock: Value(event.minStock),
        canBeSold: Value(event.canBeSold),
        canBePurchased: Value(event.canBePurchased),
        isRawMaterial: Value(event.isRawMaterial),
        isFinishedGood: Value(event.isFinishedGood),
      ));

      for (var unit in event.units) {
        await repository.addProductUnit(unit.copyWith(productId: Value(productId)));
      }
    } on Failure catch (e) {
      emit(InventoryError(e.message));
    } catch (e) {
      emit(InventoryError(e.toString()));
    }
  }

  Future<void> _onUpdate(UpdateProduct event, Emitter<InventoryState> emit) async {
    try {
      await repository.updateProduct(event.product.toCompanion(true));
    } on Failure catch (e) {
      emit(InventoryError(e.message));
    } catch (e) {
      emit(InventoryError(e.toString()));
    }
  }

  Future<void> _onDelete(DeleteProduct event, Emitter<InventoryState> emit) async {
    try {
      await repository.deleteProduct(event.id);
    } catch (e) {
      emit(InventoryError(e.toString()));
    }
  }

  void _onSearch(SearchProducts event, Emitter<InventoryState> emit) {
    if (state is InventoryLoaded) {
      final current = state as InventoryLoaded;
      final filtered = event.query.isEmpty
          ? current.products
          : current.products
          .where((p) =>
      p.name.contains(event.query) ||
          (p.barcode?.contains(event.query) ?? false))
          .toList();
      emit(current.copyWith(filtered: filtered));
    }
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}

class _InventoryUpdated extends InventoryEvent {
  final List<Product> products;
  _InventoryUpdated(this.products);
  @override
  List<Object?> get props => [products];
}
