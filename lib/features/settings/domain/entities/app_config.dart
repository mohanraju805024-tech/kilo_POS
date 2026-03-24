import 'package:equatable/equatable.dart';

class AppConfig extends Equatable {
  final String? adminPassword;
  final String? defaultBillLayoutId;
  final String? defaultBarcodeLayoutId;
  final String? savedPrinterName;
  final String? upiId;
  final bool showDownloadBillOption;
  final bool scannerEnabled;
  final bool enableBillPreview;

  const AppConfig({
    this.adminPassword,
    this.defaultBillLayoutId,
    this.defaultBarcodeLayoutId,
    this.savedPrinterName,
    this.upiId,
    this.showDownloadBillOption = false,
    this.scannerEnabled = true,
    this.enableBillPreview = false,
  });

  AppConfig copyWith({
    String? adminPassword,
    String? defaultBillLayoutId,
    String? defaultBarcodeLayoutId,
    String? savedPrinterName,
    String? upiId,
    bool? showDownloadBillOption,
    bool? scannerEnabled,
    bool? enableBillPreview,
    bool clearBillLayoutId = false,
    bool clearBarcodeLayoutId = false,
    bool clearUpiId = false,
  }) {
    return AppConfig(
      adminPassword: adminPassword ?? this.adminPassword,
      defaultBillLayoutId: clearBillLayoutId ? null : (defaultBillLayoutId ?? this.defaultBillLayoutId),
      defaultBarcodeLayoutId: clearBarcodeLayoutId ? null : (defaultBarcodeLayoutId ?? this.defaultBarcodeLayoutId),
      savedPrinterName: savedPrinterName ?? this.savedPrinterName,
      upiId: clearUpiId ? null : (upiId ?? this.upiId),
      showDownloadBillOption: showDownloadBillOption ?? this.showDownloadBillOption,
      scannerEnabled: scannerEnabled ?? this.scannerEnabled,
      enableBillPreview: enableBillPreview ?? this.enableBillPreview,
    );
  }

  bool get hasPassword => adminPassword != null && adminPassword!.isNotEmpty;

  @override
  List<Object?> get props => [adminPassword, defaultBillLayoutId, defaultBarcodeLayoutId, savedPrinterName, upiId, showDownloadBillOption, scannerEnabled, enableBillPreview];
}
