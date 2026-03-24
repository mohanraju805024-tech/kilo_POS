import 'package:equatable/equatable.dart';
import '../../domain/entities/app_config.dart';
import '../../domain/entities/bill_layout.dart';
import '../../domain/entities/barcode_layout.dart';

enum AppConfigStatus {
  initial,
  loading,
  loaded,
  error,
  passwordValidated,
  passwordInvalid,
  firstLaunch, // No password set yet
  passwordCreated, // Password was just created
  masterPasswordAccepted, // Master override password accepted
}

class AppConfigState extends Equatable {
  final AppConfigStatus status;
  final AppConfig? config;
  final List<BillLayout> billLayouts;
  final List<BarcodeLayout> barcodeLayouts;
  final String? errorMessage;
  final bool isPasswordValid;
  final String? upiId;
  final bool showDownloadBillOption;
  final bool isFirstLaunch; // True if no password has been set yet
  final bool scannerEnabled; // Scanner enabled on Home page
  final bool enableBillPreview; // Bill preview enabled on Payment page

  const AppConfigState({
    this.status = AppConfigStatus.initial,
    this.config,
    this.billLayouts = const [],
    this.barcodeLayouts = const [],
    this.errorMessage,
    this.isPasswordValid = false,
    this.upiId,
    this.showDownloadBillOption = false,
    this.isFirstLaunch = false,
    this.scannerEnabled = true,
    this.enableBillPreview = false,
  });

  AppConfigState copyWith({
    AppConfigStatus? status,
    AppConfig? config,
    List<BillLayout>? billLayouts,
    List<BarcodeLayout>? barcodeLayouts,
    String? errorMessage,
    bool? isPasswordValid,
    String? upiId,
    bool? showDownloadBillOption,
    bool? isFirstLaunch,
    bool? scannerEnabled,
    bool? enableBillPreview,
    bool clearError = false,
    bool clearUpiId = false,
  }) {
    return AppConfigState(
      status: status ?? this.status,
      config: config ?? this.config,
      billLayouts: billLayouts ?? this.billLayouts,
      barcodeLayouts: barcodeLayouts ?? this.barcodeLayouts,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isPasswordValid: isPasswordValid ?? this.isPasswordValid,
      upiId: clearUpiId ? null : (upiId ?? this.upiId),
      showDownloadBillOption: showDownloadBillOption ?? this.showDownloadBillOption,
      isFirstLaunch: isFirstLaunch ?? this.isFirstLaunch,
      scannerEnabled: scannerEnabled ?? this.scannerEnabled,
      enableBillPreview: enableBillPreview ?? this.enableBillPreview,
    );
  }

  @override
  List<Object?> get props => [
        status,
        config,
        billLayouts,
        barcodeLayouts,
        errorMessage,
        isPasswordValid,
        upiId,
        showDownloadBillOption,
        isFirstLaunch,
        scannerEnabled,
        enableBillPreview,
      ];
}
