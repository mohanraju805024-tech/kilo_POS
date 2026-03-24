import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/data/backup_service.dart';

// Events
abstract class BackupEvent extends Equatable {
  const BackupEvent();

  @override
  List<Object?> get props => [];
}

class LoadBackupListEvent extends BackupEvent {}

class CreateBackupEvent extends BackupEvent {}

class RestoreBackupEvent extends BackupEvent {
  final String backupPath;

  const RestoreBackupEvent(this.backupPath);

  @override
  List<Object?> get props => [backupPath];
}

/// 1-Click Auto Restore Event - automatically detects and restores latest backup
class AutoRestoreEvent extends BackupEvent {}

/// Event to trigger file picker fallback when no auto backup is found
class RestoreFromPickerEvent extends BackupEvent {
  final String backupPath;

  const RestoreFromPickerEvent(this.backupPath);

  @override
  List<Object?> get props => [backupPath];
}

class DeleteBackupEvent extends BackupEvent {
  final String backupPath;

  const DeleteBackupEvent(this.backupPath);

  @override
  List<Object?> get props => [backupPath];
}

// States
enum BackupStatus {
  initial,
  loading,
  loaded,
  creating,
  scanning,  // Scanning for latest backup
  restoring,
  success,
  error,
  needsFilePicker,  // No auto backup found, need to use file picker
}

class BackupState extends Equatable {
  final BackupStatus status;
  final List<BackupInfo> backups;
  final String? errorMessage;
  final String? successMessage;
  final DateTime? latestBackupTimestamp;
  final bool needsRestart;

  const BackupState({
    this.status = BackupStatus.initial,
    this.backups = const [],
    this.errorMessage,
    this.successMessage,
    this.latestBackupTimestamp,
    this.needsRestart = false,
  });

  BackupState copyWith({
    BackupStatus? status,
    List<BackupInfo>? backups,
    String? errorMessage,
    String? successMessage,
    DateTime? latestBackupTimestamp,
    bool clearError = false,
    bool clearSuccess = false,
    bool clearLatestBackup = false,
    bool? needsRestart,
  }) {
    return BackupState(
      status: status ?? this.status,
      backups: backups ?? this.backups,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
      latestBackupTimestamp: clearLatestBackup ? null : (latestBackupTimestamp ?? this.latestBackupTimestamp),
      needsRestart: needsRestart ?? this.needsRestart,
    );
  }

  @override
  List<Object?> get props => [status, backups, errorMessage, successMessage, latestBackupTimestamp, needsRestart];
}

// Bloc
class BackupBloc extends Bloc<BackupEvent, BackupState> {
  BackupBloc() : super(const BackupState()) {
    on<LoadBackupListEvent>(_onLoadBackupList);
    on<CreateBackupEvent>(_onCreateBackup);
    on<RestoreBackupEvent>(_onRestoreBackup);
    on<AutoRestoreEvent>(_onAutoRestore);
    on<RestoreFromPickerEvent>(_onRestoreFromPicker);
    on<DeleteBackupEvent>(_onDeleteBackup);
  }

  Future<void> _onLoadBackupList(
    LoadBackupListEvent event,
    Emitter<BackupState> emit,
  ) async {
    emit(state.copyWith(status: BackupStatus.loading));

    final result = await BackupService.getBackupList();

    result.fold(
      (failure) => emit(state.copyWith(
        status: BackupStatus.error,
        errorMessage: failure.message,
      )),
      (backups) => emit(state.copyWith(
        status: BackupStatus.loaded,
        backups: backups,
      )),
    );
  }

  Future<void> _onCreateBackup(
    CreateBackupEvent event,
    Emitter<BackupState> emit,
  ) async {
    emit(state.copyWith(status: BackupStatus.creating));

    final result = await BackupService.createBackup();

    result.fold(
      (failure) => emit(state.copyWith(
        status: BackupStatus.error,
        errorMessage: failure.message,
      )),
      (backup) => emit(state.copyWith(
        status: BackupStatus.success,
        successMessage: 'Backup created successfully',
      )),
    );

    // Reload backup list
    add(LoadBackupListEvent());
  }

  Future<void> _onRestoreBackup(
    RestoreBackupEvent event,
    Emitter<BackupState> emit,
  ) async {
    emit(state.copyWith(status: BackupStatus.restoring));

    final result = await BackupService.restoreBackup(event.backupPath);

    result.fold(
      (failure) => emit(state.copyWith(
        status: BackupStatus.error,
        errorMessage: failure.message,
      )),
      (_) => emit(state.copyWith(
        status: BackupStatus.success,
        successMessage: 'Restore Successful! The app must now close to load your data. Please reopen it.',
        needsRestart: true,
      )),
    );
  }

  /// Handle 1-Click Auto Restore - scan for latest backup and restore
  Future<void> _onAutoRestore(
    AutoRestoreEvent event,
    Emitter<BackupState> emit,
  ) async {
    emit(state.copyWith(
      status: BackupStatus.scanning,
      clearError: true,
      clearSuccess: true,
    ));

    // First, scan for the latest backup
    final latestResult = await BackupService.getLatestBackup();

    await latestResult.fold(
      (failure) async {
        // If scanning failed (e.g., permission denied), fall back to file picker
        emit(state.copyWith(
          status: BackupStatus.needsFilePicker,
          errorMessage: 'Could not find auto backup. Please select manually.',
        ));
      },
      (latestBackupPath) async {
        if (latestBackupPath == null) {
          // No backup found - trigger file picker fallback
          emit(state.copyWith(
            status: BackupStatus.needsFilePicker,
            errorMessage: 'No backup found. Please select a backup folder.',
          ));
        } else {
          // Found a backup - restore immediately
          emit(state.copyWith(status: BackupStatus.restoring));
          
          final restoreResult = await BackupService.restoreBackup(latestBackupPath);
          
          restoreResult.fold(
            (failure) => emit(state.copyWith(
              status: BackupStatus.error,
              errorMessage: failure.message,
            )),
            (_) => emit(state.copyWith(
              status: BackupStatus.success,
              successMessage: 'Restore Successful! The app must now close to load your data. Please reopen it.',
              needsRestart: true,
            )),
          );
        }
      },
    );
  }

  /// Handle restore from file picker selection
  Future<void> _onRestoreFromPicker(
    RestoreFromPickerEvent event,
    Emitter<BackupState> emit,
  ) async {
    emit(state.copyWith(status: BackupStatus.restoring, clearError: true));

    final result = await BackupService.restoreBackup(event.backupPath);

    result.fold(
      (failure) => emit(state.copyWith(
        status: BackupStatus.error,
        errorMessage: failure.message,
      )),
      (_) => emit(state.copyWith(
        status: BackupStatus.success,
        successMessage: 'Restore Successful! The app must now close to load your data. Please reopen it.',
        needsRestart: true,
      )),
    );
  }

  Future<void> _onDeleteBackup(
    DeleteBackupEvent event,
    Emitter<BackupState> emit,
  ) async {
    final result = await BackupService.deleteBackup(event.backupPath);

    result.fold(
      (failure) => emit(state.copyWith(
        status: BackupStatus.error,
        errorMessage: failure.message,
      )),
      (_) => emit(state.copyWith(
        status: BackupStatus.success,
        successMessage: 'Backup deleted successfully',
      )),
    );

    // Reload backup list
    add(LoadBackupListEvent());
  }
}
