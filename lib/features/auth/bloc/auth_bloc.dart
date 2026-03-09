import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/database/app_database.dart';
import '../../../core/di/injection.dart';

abstract class AuthEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoginRequested extends AuthEvent {
  final String username;
  final String password;
  final bool rememberMe;
  LoginRequested(this.username, this.password, {this.rememberMe = false});
  @override
  List<Object?> get props => [username, password, rememberMe];
}

class BiometricLoginRequested extends AuthEvent {}

class CheckSavedAuthRequested extends AuthEvent {}

class LogoutRequested extends AuthEvent {}

abstract class AuthState extends Equatable {
  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {}
class AuthLoading extends AuthState {}
class Authenticated extends AuthState {
  final User user;
  Authenticated(this.user);
  @override
  List<Object?> get props => [user];
}
class Unauthenticated extends AuthState {
  final bool canUseBiometrics;
  final bool canUsePin; // ميزة جديدة
  final String? savedUsername;
  Unauthenticated({this.canUseBiometrics = false, this.canUsePin = false, this.savedUsername});
  @override
  List<Object?> get props => [canUseBiometrics, canUsePin, savedUsername];
}
class AuthError extends AuthState {
  final String message;
  AuthError(this.message);
  @override
  List<Object?> get props => [message];
}

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthService authService;

  AuthBloc(this.authService) : super(AuthInitial()) {
    on<CheckSavedAuthRequested>((event, emit) async {
      final credentials = await authService.getSavedCredentials();
      final canBiometric = await authService.canUseBiometrics();
      
      // التحقق من وجود رمز PIN في الإعدادات
      final settings = await sl<AppDatabase>().settingsDao.getSettings();
      final canPin = settings?.quickPin != null && settings!.quickPin!.isNotEmpty;

      emit(Unauthenticated(
        canUseBiometrics: canBiometric && credentials['username'] != null,
        canUsePin: canPin && credentials['username'] != null,
        savedUsername: credentials['username'],
      ));
    });

    on<LoginRequested>((event, emit) async {
      emit(AuthLoading());
      final success = await authService.login(
        event.username, 
        event.password, 
        rememberMe: event.rememberMe
      );
      if (success) {
        emit(Authenticated(authService.currentUser!));
      } else {
        emit(AuthError('اسم المستخدم أو كلمة المرور غير صحيحة'));
      }
    });

    on<BiometricLoginRequested>((event, emit) async {
      emit(AuthLoading());
      final success = await authService.authenticateWithBiometrics();
      if (success) {
        emit(Authenticated(authService.currentUser!));
      } else {
        final credentials = await authService.getSavedCredentials();
        final settings = await sl<AppDatabase>().settingsDao.getSettings();
        final canPin = settings?.quickPin != null && settings!.quickPin!.isNotEmpty;
        
        emit(Unauthenticated(
          canUseBiometrics: true,
          canUsePin: canPin,
          savedUsername: credentials['username'],
        ));
        emit(AuthError('فشلت عملية المصادقة الحيوية'));
      }
    });

    on<LogoutRequested>((event, emit) async {
      authService.logout();
      final credentials = await authService.getSavedCredentials();
      final canBiometric = await authService.canUseBiometrics();
      final settings = await sl<AppDatabase>().settingsDao.getSettings();
      final canPin = settings?.quickPin != null && settings!.quickPin!.isNotEmpty;

      emit(Unauthenticated(
        canUseBiometrics: canBiometric && credentials['username'] != null,
        canUsePin: canPin && credentials['username'] != null,
        savedUsername: credentials['username'],
      ));
    });
  }
}
