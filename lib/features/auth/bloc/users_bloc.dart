import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';
import '../../../core/repositories/users_repository.dart';

abstract class UsersEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadUsers extends UsersEvent {}

class AddUser extends UsersEvent {
  final String username;
  final String password;
  final String role;
  final int? roleId; // أضفت هذا الحقل المفقود

  AddUser({
    required this.username, 
    required this.password, 
    required this.role,
    this.roleId, // أضفت هذا
  });

  @override
  List<Object?> get props => [username, password, role, roleId];
}

abstract class UsersState extends Equatable {
  @override
  List<Object?> get props => [];
}

class UsersInitial extends UsersState {}
class UsersLoading extends UsersState {}
class UsersLoaded extends UsersState {
  final List<User> users;
  UsersLoaded(this.users);
  @override
  List<Object?> get props => [users];
}
class UsersError extends UsersState {
  final String message;
  UsersError(this.message);
  @override
  List<Object?> get props => [message];
}

class UsersBloc extends Bloc<UsersEvent, UsersState> {
  final UsersRepository repository;

  UsersBloc(this.repository) : super(UsersInitial()) {
    on<LoadUsers>((event, emit) async {
      emit(UsersLoading());
      try {
        final users = await repository.getAllUsers();
        emit(UsersLoaded(users));
      } catch (e) {
        emit(UsersError(e.toString()));
      }
    });

    on<AddUser>((event, emit) async {
      try {
        await repository.addUser(UsersCompanion(
          username: Value(event.username),
          password: Value(event.password),
          role: Value(event.role),
          roleId: Value(event.roleId), // تمرير معرف المجموعة لقاعدة البيانات
        ));
        add(LoadUsers());
      } catch (e) {
        emit(UsersError(e.toString()));
      }
    });
  }
}
