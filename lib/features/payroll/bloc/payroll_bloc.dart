import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';
import '../../../core/repositories/payroll_repository.dart';
import '../../../core/error/failures.dart';

// ── Events ──
abstract class PayrollEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadEmployees extends PayrollEvent {}

class AddEmployee extends PayrollEvent {
  final String name;
  final String employeeNumber;
  final String? phone;
  final String? position;
  final double basicSalary;
  AddEmployee({required this.name, required this.employeeNumber, this.phone, this.position, required this.basicSalary});
  @override
  List<Object?> get props => [name, employeeNumber, phone, position, basicSalary];
}

class LoadSalarySlips extends PayrollEvent {}

class CreateSalarySlip extends PayrollEvent {
  final int employeeId;
  final int month;
  final int year;
  final List<SalarySlipItem> items; // This might need a custom DTO or Companion
  CreateSalarySlip({required this.employeeId, required this.month, required this.year, required this.items});
}

class _EmployeesUpdated extends PayrollEvent {
  final List<Employee> employees;
  _EmployeesUpdated(this.employees);
}

class _SalarySlipsUpdated extends PayrollEvent {
  final List<SalarySlip> slips;
  _SalarySlipsUpdated(this.slips);
}

// ── States ──
abstract class PayrollState extends Equatable {
  @override
  List<Object?> get props => [];
}

class PayrollInitial extends PayrollState {}
class PayrollLoading extends PayrollState {}

class PayrollLoaded extends PayrollState {
  final List<Employee> employees;
  final List<SalarySlip> salarySlips;
  PayrollLoaded({this.employees = const [], this.salarySlips = const []});
  @override
  List<Object?> get props => [employees, salarySlips];
}

class PayrollError extends PayrollState {
  final String message;
  PayrollError(this.message);
  @override
  List<Object?> get props => [message];
}

// ── BLoC ──
class PayrollBloc extends Bloc<PayrollEvent, PayrollState> {
  final PayrollRepository repository;
  StreamSubscription? _employeesSubscription;
  StreamSubscription? _slipsSubscription;

  PayrollBloc(this.repository) : super(PayrollInitial()) {
    on<LoadEmployees>(_onLoadEmployees);
    on<AddEmployee>(_onAddEmployee);
    on<LoadSalarySlips>(_onLoadSlips);
    on<_EmployeesUpdated>(_onEmployeesUpdated);
    on<_SalarySlipsUpdated>(_onSlipsUpdated);
  }

  void _onLoadEmployees(LoadEmployees event, Emitter<PayrollState> emit) {
    emit(PayrollLoading());
    _employeesSubscription?.cancel();
    _employeesSubscription = repository.watchAllEmployees().listen((employees) {
      add(_EmployeesUpdated(employees));
    });
  }

  void _onEmployeesUpdated(_EmployeesUpdated event, Emitter<PayrollState> emit) {
    final currentSlips = state is PayrollLoaded ? (state as PayrollLoaded).salarySlips : <SalarySlip>[];
    emit(PayrollLoaded(employees: event.employees, salarySlips: currentSlips));
  }

  void _onLoadSlips(LoadSalarySlips event, Emitter<PayrollState> emit) {
    _slipsSubscription?.cancel();
    _slipsSubscription = repository.watchSalarySlips().listen((slips) {
      add(_SalarySlipsUpdated(slips));
    });
  }

  void _onSlipsUpdated(_SalarySlipsUpdated event, Emitter<PayrollState> emit) {
    final currentEmployees = state is PayrollLoaded ? (state as PayrollLoaded).employees : <Employee>[];
    emit(PayrollLoaded(employees: currentEmployees, salarySlips: event.slips));
  }

  Future<void> _onAddEmployee(AddEmployee event, Emitter<PayrollState> emit) async {
    try {
      await repository.addEmployee(EmployeesCompanion(
        name: Value(event.name),
        employeeNumber: Value(event.employeeNumber),
        phone: Value(event.phone),
        position: Value(event.position),
        basicSalary: Value(event.basicSalary),
      ));
    } on Failure catch (e) {
      emit(PayrollError(e.message));
    } catch (e) {
      emit(PayrollError(e.toString()));
    }
  }

  @override
  Future<void> close() {
    _employeesSubscription?.cancel();
    _slipsSubscription?.cancel();
    return super.close();
  }
}
