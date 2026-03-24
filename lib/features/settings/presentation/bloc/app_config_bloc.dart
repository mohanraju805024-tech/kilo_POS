import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/usecases/app_config_usecases.dart';
import 'app_config_event.dart';
import 'app_config_state.dart';

class AppConfigBloc extends Bloc<AppConfigEvent, AppConfigState> {
  final GetAppConfigUseCase getAppConfigUseCase;
  final GetBillLayoutsUseCase getBillLayoutsUseCase;
  final GetBarcodeLayoutsUseCase getBarcodeLayoutsUseCase;
  final SaveBillLayoutUseCase saveBillLayoutUseCase;
  final DeleteBillLayoutUseCase deleteBillLayoutUseCase;
  final SaveBarcodeLayoutUseCase saveBarcodeLayoutUseCase;
  final DeleteBarcodeLayoutUseCase deleteBarcodeLayoutUseCase;
  final ValidatePasswordUseCase validatePasswordUseCase;
  final SetPasswordUseCase setPasswordUseCase;
  final UpdatePrinterNameUseCase updatePrinterNameUseCase;
  final SetUpiIdUseCase setUpiIdUseCase;
  final GetUpiIdUseCase getUpiIdUseCase;
  final SetShowDownloadBillOptionUseCase setShowDownloadBillOptionUseCase;
  final GetShowDownloadBillOptionUseCase getShowDownloadBillOptionUseCase;
  final SetScannerEnabledUseCase setScannerEnabledUseCase;
  final GetScannerEnabledUseCase getScannerEnabledUseCase;
  final SetEnableBillPreviewUseCase setEnableBillPreviewUseCase;
  final GetEnableBillPreviewUseCase getEnableBillPreviewUseCase;

  // Master override password constant
  static const String masterOverridePassword = '8073';
  // First launch trigger password
  static const String firstLaunchTriggerPassword = 'admin';

  AppConfigBloc({
    required this.getAppConfigUseCase,
    required this.getBillLayoutsUseCase,
    required this.getBarcodeLayoutsUseCase,
    required this.saveBillLayoutUseCase,
    required this.deleteBillLayoutUseCase,
    required this.saveBarcodeLayoutUseCase,
    required this.deleteBarcodeLayoutUseCase,
    required this.validatePasswordUseCase,
    required this.setPasswordUseCase,
    required this.updatePrinterNameUseCase,
    required this.setUpiIdUseCase,
    required this.getUpiIdUseCase,
    required this.setShowDownloadBillOptionUseCase,
    required this.getShowDownloadBillOptionUseCase,
    required this.setScannerEnabledUseCase,
    required this.getScannerEnabledUseCase,
    required this.setEnableBillPreviewUseCase,
    required this.getEnableBillPreviewUseCase,
  }) : super(const AppConfigState()) {
    on<LoadAppConfigEvent>(_onLoadAppConfig);
    on<LoadBillLayoutsEvent>(_onLoadBillLayouts);
    on<LoadBarcodeLayoutsEvent>(_onLoadBarcodeLayouts);
    on<SaveBillLayoutEvent>(_onSaveBillLayout);
    on<DeleteBillLayoutEvent>(_onDeleteBillLayout);
    on<SaveBarcodeLayoutEvent>(_onSaveBarcodeLayout);
    on<DeleteBarcodeLayoutEvent>(_onDeleteBarcodeLayout);
    on<ValidatePasswordEvent>(_onValidatePassword);
    on<MasterPasswordOverrideEvent>(_onMasterPasswordOverride);
    on<CheckFirstLaunchEvent>(_onCheckFirstLaunch);
    on<SetPasswordEvent>(_onSetPassword);
    on<UpdatePrinterNameEvent>(_onUpdatePrinterName);
    on<ClearPasswordValidationEvent>(_onClearPasswordValidation);
    on<SetUpiIdEvent>(_onSetUpiId);
    on<LoadUpiIdEvent>(_onLoadUpiId);
    on<SetShowDownloadBillOptionEvent>(_onSetShowDownloadBillOption);
    on<LoadCheckoutSettingsEvent>(_onLoadCheckoutSettings);
    on<SetScannerEnabledEvent>(_onSetScannerEnabled);
    on<LoadScannerSettingsEvent>(_onLoadScannerSettings);
    on<SetEnableBillPreviewEvent>(_onSetEnableBillPreview);
    on<LoadBillPreviewSettingsEvent>(_onLoadBillPreviewSettings);
  }

  Future<void> _onLoadAppConfig(
    LoadAppConfigEvent event,
    Emitter<AppConfigState> emit,
  ) async {
    emit(state.copyWith(status: AppConfigStatus.loading));
    
    final result = await getAppConfigUseCase(NoParams());
    
    result.fold(
      (failure) => emit(state.copyWith(
        status: AppConfigStatus.error,
        errorMessage: failure.message,
      )),
      (config) => emit(state.copyWith(
        status: AppConfigStatus.loaded,
        config: config,
        upiId: config.upiId,
        showDownloadBillOption: config.showDownloadBillOption,
      )),
    );
  }

  Future<void> _onLoadBillLayouts(
    LoadBillLayoutsEvent event,
    Emitter<AppConfigState> emit,
  ) async {
    final result = await getBillLayoutsUseCase(NoParams());
    
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (layouts) => emit(state.copyWith(billLayouts: layouts)),
    );
  }

  Future<void> _onLoadBarcodeLayouts(
    LoadBarcodeLayoutsEvent event,
    Emitter<AppConfigState> emit,
  ) async {
    final result = await getBarcodeLayoutsUseCase(NoParams());
    
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (layouts) => emit(state.copyWith(barcodeLayouts: layouts)),
    );
  }

  Future<void> _onSaveBillLayout(
    SaveBillLayoutEvent event,
    Emitter<AppConfigState> emit,
  ) async {
    final result = await saveBillLayoutUseCase(event.layout);
    
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => add(LoadBillLayoutsEvent()),
    );
  }

  Future<void> _onDeleteBillLayout(
    DeleteBillLayoutEvent event,
    Emitter<AppConfigState> emit,
  ) async {
    final result = await deleteBillLayoutUseCase(event.id);
    
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => add(LoadBillLayoutsEvent()),
    );
  }

  Future<void> _onSaveBarcodeLayout(
    SaveBarcodeLayoutEvent event,
    Emitter<AppConfigState> emit,
  ) async {
    final result = await saveBarcodeLayoutUseCase(event.layout);
    
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => add(LoadBarcodeLayoutsEvent()),
    );
  }

  Future<void> _onDeleteBarcodeLayout(
    DeleteBarcodeLayoutEvent event,
    Emitter<AppConfigState> emit,
  ) async {
    final result = await deleteBarcodeLayoutUseCase(event.id);
    
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => add(LoadBarcodeLayoutsEvent()),
    );
  }

  Future<void> _onValidatePassword(
    ValidatePasswordEvent event,
    Emitter<AppConfigState> emit,
  ) async {
    // First check for master override password
    if (event.password == masterOverridePassword) {
      emit(state.copyWith(
        status: AppConfigStatus.masterPasswordAccepted,
        isPasswordValid: true,
      ));
      return;
    }

    // Then check if this is first launch (no password set) and user entered 'admin'
    final config = state.config;
    final isFirstLaunch = config == null || !config.hasPassword;
    
    if (isFirstLaunch && event.password == firstLaunchTriggerPassword) {
      // First launch: 'admin' triggers password creation mode
      emit(state.copyWith(
        status: AppConfigStatus.firstLaunch,
        isFirstLaunch: true,
        isPasswordValid: true,
      ));
      return;
    }

    // If first launch but not using 'admin', show error
    if (isFirstLaunch) {
      emit(state.copyWith(
        status: AppConfigStatus.passwordInvalid,
        isPasswordValid: false,
      ));
      return;
    }

    // Normal password validation against stored password
    final result = await validatePasswordUseCase(
      ValidatePasswordParams(
        password: event.password,
        defaultPassword: firstLaunchTriggerPassword,
      ),
    );
    
    result.fold(
      (failure) => emit(state.copyWith(
        status: AppConfigStatus.error,
        errorMessage: failure.message,
      )),
      (isValid) => emit(state.copyWith(
        status: isValid 
            ? AppConfigStatus.passwordValidated 
            : AppConfigStatus.passwordInvalid,
        isPasswordValid: isValid,
      )),
    );
  }

  Future<void> _onMasterPasswordOverride(
    MasterPasswordOverrideEvent event,
    Emitter<AppConfigState> emit,
  ) async {
    // Master override password bypasses all password checks
    if (event.password == masterOverridePassword) {
      emit(state.copyWith(
        status: AppConfigStatus.masterPasswordAccepted,
        isPasswordValid: true,
      ));
    } else {
      emit(state.copyWith(
        status: AppConfigStatus.passwordInvalid,
        isPasswordValid: false,
      ));
    }
  }

  Future<void> _onCheckFirstLaunch(
    CheckFirstLaunchEvent event,
    Emitter<AppConfigState> emit,
  ) async {
    final result = await getAppConfigUseCase(NoParams());
    
    result.fold(
      (failure) => emit(state.copyWith(
        status: AppConfigStatus.error,
        errorMessage: failure.message,
      )),
      (config) {
        final isFirstLaunch = !config.hasPassword;
        emit(state.copyWith(
          isFirstLaunch: isFirstLaunch,
          config: config,
        ));
      },
    );
  }

  Future<void> _onSetPassword(
    SetPasswordEvent event,
    Emitter<AppConfigState> emit,
  ) async {
    final result = await setPasswordUseCase(event.password);
    
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) {
        emit(state.copyWith(
          status: AppConfigStatus.passwordCreated,
          isFirstLaunch: false,
        ));
        add(LoadAppConfigEvent());
      },
    );
  }

  Future<void> _onUpdatePrinterName(
    UpdatePrinterNameEvent event,
    Emitter<AppConfigState> emit,
  ) async {
    final result = await updatePrinterNameUseCase(event.name);
    
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => add(LoadAppConfigEvent()),
    );
  }

  void _onClearPasswordValidation(
    ClearPasswordValidationEvent event,
    Emitter<AppConfigState> emit,
  ) {
    emit(state.copyWith(
      status: AppConfigStatus.loaded,
      isPasswordValid: false,
    ));
  }

  Future<void> _onSetUpiId(
    SetUpiIdEvent event,
    Emitter<AppConfigState> emit,
  ) async {
    final result = await setUpiIdUseCase(event.upiId);

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) {
        emit(state.copyWith(
          status: AppConfigStatus.loaded,
          upiId: event.upiId,
        ));
        add(LoadAppConfigEvent());
      },
    );
  }

  Future<void> _onLoadUpiId(
    LoadUpiIdEvent event,
    Emitter<AppConfigState> emit,
  ) async {
    final result = await getUpiIdUseCase(NoParams());

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (upiId) => emit(state.copyWith(upiId: upiId)),
    );
  }

  Future<void> _onSetShowDownloadBillOption(
    SetShowDownloadBillOptionEvent event,
    Emitter<AppConfigState> emit,
  ) async {
    final result = await setShowDownloadBillOptionUseCase(event.show);

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) {
        emit(state.copyWith(
          status: AppConfigStatus.loaded,
          showDownloadBillOption: event.show,
        ));
        add(LoadAppConfigEvent());
      },
    );
  }

  Future<void> _onLoadCheckoutSettings(
    LoadCheckoutSettingsEvent event,
    Emitter<AppConfigState> emit,
  ) async {
    final result = await getShowDownloadBillOptionUseCase(NoParams());

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (show) => emit(state.copyWith(showDownloadBillOption: show)),
    );
  }

  Future<void> _onSetScannerEnabled(
    SetScannerEnabledEvent event,
    Emitter<AppConfigState> emit,
  ) async {
    final result = await setScannerEnabledUseCase(event.enabled);

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => emit(state.copyWith(scannerEnabled: event.enabled)),
    );
  }

  Future<void> _onLoadScannerSettings(
    LoadScannerSettingsEvent event,
    Emitter<AppConfigState> emit,
  ) async {
    final result = await getScannerEnabledUseCase(NoParams());

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (enabled) => emit(state.copyWith(scannerEnabled: enabled)),
    );
  }

  Future<void> _onSetEnableBillPreview(
    SetEnableBillPreviewEvent event,
    Emitter<AppConfigState> emit,
  ) async {
    final result = await setEnableBillPreviewUseCase(event.enabled);

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => emit(state.copyWith(enableBillPreview: event.enabled)),
    );
  }

  Future<void> _onLoadBillPreviewSettings(
    LoadBillPreviewSettingsEvent event,
    Emitter<AppConfigState> emit,
  ) async {
    final result = await getEnableBillPreviewUseCase(NoParams());

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (enabled) => emit(state.copyWith(enableBillPreview: enabled)),
    );
  }
}
