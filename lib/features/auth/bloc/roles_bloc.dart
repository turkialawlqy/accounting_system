import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';
import '../../../core/repositories/roles_repository.dart';

abstract class RolesEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadRoles extends RolesEvent {}

class AddRole extends RolesEvent {
  final String name;
  final String? description;
  AddRole({required this.name, this.description});
  @override
  List<Object?> get props => [name, description];
}

class UpdatePermissions extends RolesEvent {
  final int roleId;
  final Map<String, bool> permissions;
  UpdatePermissions({required this.roleId, required this.permissions});
  @override
  List<Object?> get props => [roleId, permissions];
}

abstract class RolesState extends Equatable {
  @override
  List<Object?> get props => [];
}

class RolesInitial extends RolesState {}
class RolesLoading extends RolesState {}
class RolesLoaded extends RolesState {
  final List<Role> roles;
  final Map<int, List<RolePermission>> rolePermissions;
  RolesLoaded({required this.roles, required this.rolePermissions});
  @override
  List<Object?> get props => [roles, rolePermissions];
}
class RolesError extends RolesState {
  final String message;
  RolesError(this.message);
  @override
  List<Object?> get props => [message];
}

class RolesBloc extends Bloc<RolesEvent, RolesState> {
  final RolesRepository repository;

  RolesBloc(this.repository) : super(RolesInitial()) {
    on<LoadRoles>((event, emit) async {
      emit(RolesLoading());
      try {
        final roles = await repository.getAllRoles();
        final Map<int, List<RolePermission>> permissionsMap = {};
        for (var role in roles) {
          permissionsMap[role.id] = await repository.getRolePermissions(role.id);
        }
        emit(RolesLoaded(roles: roles, rolePermissions: permissionsMap));
      } catch (e) {
        emit(RolesError(e.toString()));
      }
    });

    on<AddRole>((event, emit) async {
      try {
        await repository.addRole(RolesCompanion(
          name: Value(event.name),
          description: Value(event.description),
        ));
        add(LoadRoles());
      } catch (e) {
        emit(RolesError(e.toString()));
      }
    });

    on<UpdatePermissions>((event, emit) async {
      try {
        await repository.updatePermissions(event.roleId, event.permissions);
        add(LoadRoles());
      } catch (e) {
        emit(RolesError(e.toString()));
      }
    });
  }
}
