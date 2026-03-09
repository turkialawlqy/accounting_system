import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';
import '../../../core/repositories/accounts_repository.dart';

abstract class AccountsEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadAccounts extends AccountsEvent {}

class AddAccount extends AccountsEvent {
  final String name;
  final String code;
  final int? parentId;
  final String type;
  final bool isGroup;

  AddAccount({
    required this.name,
    required this.code,
    this.parentId,
    required this.type,
    required this.isGroup,
  });

  @override
  List<Object?> get props => [name, code, parentId, type, isGroup];
}

class UpdateAccount extends AccountsEvent {
  final Account account;
  UpdateAccount(this.account);
  @override
  List<Object?> get props => [account];
}

class DeleteAccount extends AccountsEvent {
  final int id;
  DeleteAccount(this.id);
  @override
  List<Object?> get props => [id];
}

abstract class AccountsState extends Equatable {
  @override
  List<Object?> get props => [];
}

class AccountsInitial extends AccountsState {}
class AccountsLoading extends AccountsState {}
class AccountsLoaded extends AccountsState {
  final List<Account> accounts;
  AccountsLoaded(this.accounts);
  @override
  List<Object?> get props => [accounts];
}
class AccountsError extends AccountsState {
  final String message;
  AccountsError(this.message);
  @override
  List<Object?> get props => [message];
}

class AccountsBloc extends Bloc<AccountsEvent, AccountsState> {
  final AccountsRepository repository;

  AccountsBloc(this.repository) : super(AccountsInitial()) {
    on<LoadAccounts>((event, emit) async {
      emit(AccountsLoading());
      try {
        final accounts = await repository.getAllAccounts();
        emit(AccountsLoaded(accounts));
      } catch (e) {
        emit(AccountsError(e.toString()));
      }
    });

    on<AddAccount>((event, emit) async {
      try {
        await repository.addAccount(AccountsCompanion(
          name: Value(event.name),
          code: Value(event.code),
          parentId: Value(event.parentId),
          type: Value(event.type),
          isGroup: Value(event.isGroup),
        ));
        add(LoadAccounts());
      } catch (e) {
        emit(AccountsError(e.toString()));
      }
    });

    on<UpdateAccount>((event, emit) async {
      try {
        await repository.updateAccount(event.account.toCompanion(true));
        add(LoadAccounts());
      } catch (e) {
        emit(AccountsError(e.toString()));
      }
    });

    on<DeleteAccount>((event, emit) async {
      try {
        await repository.deleteAccount(event.id);
        add(LoadAccounts());
      } catch (e) {
        emit(AccountsError(e.toString()));
      }
    });
  }
}
