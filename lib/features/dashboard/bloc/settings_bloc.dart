import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';
import '../../../core/services/settings_service.dart';

abstract class SettingsEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadSettings extends SettingsEvent {}

class UpdateAppSettings extends SettingsEvent {
  final String companyName;
  final String? phone;
  final String? email;
  final String? address;
  final String? taxNumber;
  final String? logoPath;
  final String currency;
  final bool vatEnabled;
  final double vatRate;
  final String? quickPin;
  final bool biometricsEnabled;

  UpdateAppSettings({
    required this.companyName,
    this.phone,
    this.email,
    this.address,
    this.taxNumber,
    this.logoPath,
    required this.currency,
    required this.vatEnabled,
    required this.vatRate,
    this.quickPin,
    required this.biometricsEnabled,
  });

  @override
  List<Object?> get props => [
        companyName,
        phone,
        email,
        address,
        taxNumber,
        logoPath,
        currency,
        vatEnabled,
        vatRate,
        quickPin,
        biometricsEnabled
      ];
}

abstract class SettingsState extends Equatable {
  @override
  List<Object?> get props => [];
}

class SettingsInitial extends SettingsState {}
class SettingsLoading extends SettingsState {}
class SettingsLoaded extends SettingsState {
  final AppSetting settings;
  SettingsLoaded(this.settings);
  @override
  List<Object?> get props => [settings];
}
class SettingsError extends SettingsState {
  final String message;
  SettingsError(this.message);
  @override
  List<Object?> get props => [message];
}

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  final SettingsService service;

  SettingsBloc(this.service) : super(SettingsInitial()) {
    on<LoadSettings>((event, emit) async {
      emit(SettingsLoading());
      try {
        final settings = await service.getSettings();
        if (settings != null) {
          emit(SettingsLoaded(settings));
        } else {
          emit(SettingsError('لم يتم العثور على إعدادات'));
        }
      } catch (e) {
        emit(SettingsError(e.toString()));
      }
    });

    on<UpdateAppSettings>((event, emit) async {
      try {
        await service.updateSettings(AppSettingsCompanion(
          companyName: Value(event.companyName),
          phone: Value(event.phone),
          email: Value(event.email),
          address: Value(event.address),
          taxNumber: Value(event.taxNumber),
          logoPath: Value(event.logoPath),
          currency: Value(event.currency),
          vatEnabled: Value(event.vatEnabled),
          vatRate: Value(event.vatRate),
          quickPin: Value(event.quickPin),
          biometricsEnabled: Value(event.biometricsEnabled),
        ));
        add(LoadSettings());
      } catch (e) {
        emit(SettingsError(e.toString()));
      }
    });
  }
}
