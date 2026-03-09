import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';
import '../../../core/repositories/vouchers_repository.dart';

// ── Events ──
abstract class VouchersEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadVouchers extends VouchersEvent {}

class CreateVoucher extends VouchersEvent {
  final String type; // receipt, payment
  final int accountId;
  final int treasuryAccountId;
  final double amount;
  final String? description;
  final String paymentMethod;

  CreateVoucher({
    required this.type,
    required this.accountId,
    required this.treasuryAccountId,
    required this.amount,
    this.description,
    this.paymentMethod = 'نقد',
  });

  @override
  List<Object?> get props => [type, accountId, treasuryAccountId, amount, description, paymentMethod];
}

// ── States ──
abstract class VouchersState extends Equatable {
  @override
  List<Object?> get props => [];
}

class VouchersInitial extends VouchersState {}
class VouchersLoading extends VouchersState {}
class VouchersLoaded extends VouchersState {
  final List<Voucher> vouchers;
  VouchersLoaded(this.vouchers);
  @override
  List<Object?> get props => [vouchers];
}
class VoucherSuccess extends VouchersState {}
class VouchersError extends VouchersState {
  final String message;
  VouchersError(this.message);
  @override
  List<Object?> get props => [message];
}

// ── BLoC ──
class VouchersBloc extends Bloc<VouchersEvent, VouchersState> {
  final VouchersRepository repository;

  VouchersBloc(this.repository) : super(VouchersInitial()) {
    on<LoadVouchers>(_onLoad);
    on<CreateVoucher>(_onCreate);
  }

  Future<void> _onLoad(LoadVouchers event, Emitter<VouchersState> emit) async {
    emit(VouchersLoading());
    try {
      final vouchers = await repository.getAllVouchers();
      emit(VouchersLoaded(vouchers));
    } catch (e) {
      emit(VouchersError(e.toString()));
    }
  }

  Future<void> _onCreate(CreateVoucher event, Emitter<VouchersState> emit) async {
    try {
      final voucherNumber = '${event.type == 'receipt' ? 'REC' : 'PAY'}-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
      
      await repository.createVoucher(VouchersCompanion(
        voucherNumber: Value(voucherNumber),
        type: Value(event.type),
        accountId: Value(event.accountId),
        treasuryAccountId: Value(event.treasuryAccountId),
        amount: Value(event.amount),
        description: Value(event.description),
        paymentMethod: Value(event.paymentMethod),
        date: Value(DateTime.now()),
      ));
      
      emit(VoucherSuccess());
      add(LoadVouchers());
    } catch (e) {
      emit(VouchersError(e.toString()));
    }
  }
}
