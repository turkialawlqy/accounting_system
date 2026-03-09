import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';
import '../../../core/repositories/suppliers_repository.dart';
import '../../../core/error/failures.dart';

// ── Events ──
abstract class SuppliersEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadSuppliers extends SuppliersEvent {}

class AddSupplier extends SuppliersEvent {
  final String name;
  final String? phone;
  final String? email;
  final String? address;
  final String? taxNumber;
  AddSupplier({required this.name, this.phone, this.email, this.address, this.taxNumber});
  @override
  List<Object?> get props => [name, phone, email, address, taxNumber];
}

class UpdateSupplier extends SuppliersEvent {
  final Supplier supplier;
  UpdateSupplier(this.supplier);
  @override
  List<Object?> get props => [supplier];
}

class DeleteSupplier extends SuppliersEvent {
  final int id;
  DeleteSupplier(this.id);
  @override
  List<Object?> get props => [id];
}

class SearchSuppliers extends SuppliersEvent {
  final String query;
  SearchSuppliers(this.query);
  @override
  List<Object?> get props => [query];
}

class _SuppliersUpdated extends SuppliersEvent {
  final List<Supplier> suppliers;
  _SuppliersUpdated(this.suppliers);
  @override
  List<Object?> get props => [suppliers];
}

// ── States ──
abstract class SuppliersState extends Equatable {
  @override
  List<Object?> get props => [];
}

class SuppliersInitial extends SuppliersState {}
class SuppliersLoading extends SuppliersState {}

class SuppliersLoaded extends SuppliersState {
  final List<Supplier> suppliers;
  final List<Supplier> filtered;
  SuppliersLoaded({required this.suppliers, List<Supplier>? filtered})
      : filtered = filtered ?? suppliers;
  @override
  List<Object?> get props => [suppliers, filtered];
}

class SuppliersError extends SuppliersState {
  final String message;
  SuppliersError(this.message);
  @override
  List<Object?> get props => [message];
}

// ── BLoC ──
class SuppliersBloc extends Bloc<SuppliersEvent, SuppliersState> {
  final SuppliersRepository repository;
  StreamSubscription? _subscription;

  SuppliersBloc(this.repository) : super(SuppliersInitial()) {
    on<LoadSuppliers>(_onLoad);
    on<AddSupplier>(_onAdd);
    on<UpdateSupplier>(_onUpdate);
    on<DeleteSupplier>(_onDelete);
    on<SearchSuppliers>(_onSearch);
    on<_SuppliersUpdated>(_onUpdated);
  }

  void _onLoad(LoadSuppliers event, Emitter<SuppliersState> emit) {
    emit(SuppliersLoading());
    _subscription?.cancel();
    _subscription = repository.watchAllSuppliers().listen((suppliers) {
      add(_SuppliersUpdated(suppliers));
    });
  }

  void _onUpdated(_SuppliersUpdated event, Emitter<SuppliersState> emit) {
    emit(SuppliersLoaded(suppliers: event.suppliers));
  }

  Future<void> _onAdd(AddSupplier event, Emitter<SuppliersState> emit) async {
    try {
      await repository.addSupplier(SuppliersCompanion(
        name: Value(event.name),
        phone: Value(event.phone),
        email: Value(event.email),
        address: Value(event.address),
        taxNumber: Value(event.taxNumber),
      ));
    } on Failure catch (e) {
      emit(SuppliersError(e.message));
    } catch (e) {
      emit(SuppliersError(e.toString()));
    }
  }

  Future<void> _onUpdate(UpdateSupplier event, Emitter<SuppliersState> emit) async {
    try {
      await repository.updateSupplier(event.supplier.toCompanion(true));
    } on Failure catch (e) {
      emit(SuppliersError(e.message));
    } catch (e) {
      emit(SuppliersError(e.toString()));
    }
  }

  Future<void> _onDelete(DeleteSupplier event, Emitter<SuppliersState> emit) async {
    try {
      await repository.deleteSupplier(event.id);
    } catch (e) {
      emit(SuppliersError(e.toString()));
    }
  }

  void _onSearch(SearchSuppliers event, Emitter<SuppliersState> emit) {
    if (state is SuppliersLoaded) {
      final current = state as SuppliersLoaded;
      final filtered = event.query.isEmpty
          ? current.suppliers
          : current.suppliers
          .where((s) =>
      s.name.contains(event.query) ||
          (s.phone?.contains(event.query) ?? false))
          .toList();
      emit(SuppliersLoaded(suppliers: current.suppliers, filtered: filtered));
    }
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
