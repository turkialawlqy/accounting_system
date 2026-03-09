import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../core/database/app_database.dart';
import '../../../core/repositories/journal_repository.dart';

abstract class JournalEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadJournalEntries extends JournalEvent {}

abstract class JournalState extends Equatable {
  @override
  List<Object?> get props => [];
}

class JournalInitial extends JournalState {}
class JournalLoading extends JournalState {}
class JournalLoaded extends JournalState {
  final List<JournalEntry> entries;
  JournalLoaded(this.entries);
  @override
  List<Object?> get props => [entries];
}
class JournalError extends JournalState {
  final String message;
  JournalError(this.message);
  @override
  List<Object?> get props => [message];
}

class JournalBloc extends Bloc<JournalEvent, JournalState> {
  final JournalRepository repository;

  JournalBloc(this.repository) : super(JournalInitial()) {
    on<LoadJournalEntries>((event, emit) async {
      emit(JournalLoading());
      try {
        final entries = await repository.getAllEntries();
        emit(JournalLoaded(entries));
      } catch (e) {
        emit(JournalError(e.toString()));
      }
    });
  }
}
