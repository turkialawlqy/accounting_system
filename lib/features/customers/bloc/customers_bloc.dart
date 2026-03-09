import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';
import '../../../core/repositories/customers_repository.dart';
import '../../../core/error/failures.dart';

// ── Events ──
abstract class CustomersEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadCustomers extends CustomersEvent {}

class AddCustomer extends CustomersEvent {
  final String name;
  final String? phone;
  final String? email;
  final String? address;
  final String? taxNumber;
  AddCustomer({required this.name, this.phone, this.email, this.address, this.taxNumber});
  @override
  List<Object?> get props => [name, phone, email, address, taxNumber];
}

class UpdateCustomer extends CustomersEvent {
  final Customer customer;
  UpdateCustomer(this.customer);
  @override
  List<Object?> get props => [customer];
}

class DeleteCustomer extends CustomersEvent {
  final int id;
  DeleteCustomer(this.id);
  @override
  List<Object?> get props => [id];
}

class SearchCustomers extends CustomersEvent {
  final String query;
  SearchCustomers(this.query);
  @override
  List<Object?> get props => [query];
}

class _CustomersUpdated extends CustomersEvent {
  final List<Customer> customers;
  _CustomersUpdated(this.customers);
  @override
  List<Object?> get props => [customers];
}

// ── States ──
abstract class CustomersState extends Equatable {
  @override
  List<Object?> get props => [];
}

class CustomersInitial extends CustomersState {}
class CustomersLoading extends CustomersState {}

class CustomersLoaded extends CustomersState {
  final List<Customer> customers;
  final List<Customer> filtered;
  CustomersLoaded({required this.customers, List<Customer>? filtered})
      : filtered = filtered ?? customers;
  @override
  List<Object?> get props => [customers, filtered];
}

class CustomersError extends CustomersState {
  final String message;
  CustomersError(this.message);
  @override
  List<Object?> get props => [message];
}

// ── BLoC ──
class CustomersBloc extends Bloc<CustomersEvent, CustomersState> {
  final CustomersRepository repository;
  StreamSubscription? _subscription;

  CustomersBloc(this.repository) : super(CustomersInitial()) {
    on<LoadCustomers>(_onLoad);
    on<AddCustomer>(_onAdd);
    on<UpdateCustomer>(_onUpdate);
    on<DeleteCustomer>(_onDelete);
    on<SearchCustomers>(_onSearch);
    on<_CustomersUpdated>(_onUpdated); // تم التسجيل هنا
  }

  void _onLoad(LoadCustomers event, Emitter<CustomersState> emit) {
    emit(CustomersLoading());
    _subscription?.cancel();
    _subscription = repository.watchAllCustomers().listen((customers) {
      add(_CustomersUpdated(customers));
    });
  }

  void _onUpdated(_CustomersUpdated event, Emitter<CustomersState> emit) {
    emit(CustomersLoaded(customers: event.customers));
  }

  Future<void> _onAdd(AddCustomer event, Emitter<CustomersState> emit) async {
    try {
      await repository.addCustomer(CustomersCompanion(
        name: Value(event.name),
        phone: Value(event.phone),
        email: Value(event.email),
        address: Value(event.address),
        taxNumber: Value(event.taxNumber),
      ));
    } on Failure catch (e) {
      emit(CustomersError(e.message));
    } catch (e) {
      emit(CustomersError(e.toString()));
    }
  }

  Future<void> _onUpdate(UpdateCustomer event, Emitter<CustomersState> emit) async {
    try {
      await repository.updateCustomer(event.customer.toCompanion(true));
    } on Failure catch (e) {
      emit(CustomersError(e.message));
    } catch (e) {
      emit(CustomersError(e.toString()));
    }
  }

  Future<void> _onDelete(DeleteCustomer event, Emitter<CustomersState> emit) async {
    try {
      await repository.deleteCustomer(event.id);
    } catch (e) {
      emit(CustomersError(e.toString()));
    }
  }

  void _onSearch(SearchCustomers event, Emitter<CustomersState> emit) {
    if (state is CustomersLoaded) {
      final current = state as CustomersLoaded;
      final filtered = event.query.isEmpty
          ? current.customers
          : current.customers
          .where((c) =>
      c.name.contains(event.query) ||
          (c.phone?.contains(event.query) ?? false))
          .toList();
      emit(CustomersLoaded(customers: current.customers, filtered: filtered));
    }
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
