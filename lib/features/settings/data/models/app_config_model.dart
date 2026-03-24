import 'package:hive/hive.dart';
import '../../domain/entities/app_config.dart';

part 'app_config_model.g.dart';

@HiveType(typeId: 12)
class AppConfigModel extends AppConfig {
  @override
  @HiveField(0)
  final String? adminPassword;
  
  @override
  @HiveField(1)
  final String? defaultBillLayoutId;
  
  @override
  @HiveField(2)
  final String? defaultBarcodeLayoutId;
  
  @override
  @HiveField(3)
  final String? savedPrinterName;

  @override
  @HiveField(4)
  final String? upiId;

  @override
  @HiveField(5)
  final bool showDownloadBillOption;

  @override
  @HiveField(6)
  final bool scannerEnabled;

  @override
  @HiveField(7)
  final bool enableBillPreview;

  const AppConfigModel({
    this.adminPassword,
    this.defaultBillLayoutId,
    this.defaultBarcodeLayoutId,
    this.savedPrinterName,
    this.upiId,
    this.showDownloadBillOption = false,
    this.scannerEnabled = true,
    this.enableBillPreview = false,
  }) : super(
    adminPassword: adminPassword,
    defaultBillLayoutId: defaultBillLayoutId,
    defaultBarcodeLayoutId: defaultBarcodeLayoutId,
    savedPrinterName: savedPrinterName,
    upiId: upiId,
    showDownloadBillOption: showDownloadBillOption,
    scannerEnabled: scannerEnabled,
    enableBillPreview: enableBillPreview,
  );

  factory AppConfigModel.fromEntity(AppConfig config) {
    return AppConfigModel(
      adminPassword: config.adminPassword,
      defaultBillLayoutId: config.defaultBillLayoutId,
      defaultBarcodeLayoutId: config.defaultBarcodeLayoutId,
      savedPrinterName: config.savedPrinterName,
      upiId: config.upiId,
      showDownloadBillOption: config.showDownloadBillOption,
      scannerEnabled: config.scannerEnabled,
      enableBillPreview: config.enableBillPreview,
    );
  }

  AppConfig toEntity() {
    return AppConfig(
      adminPassword: adminPassword,
      defaultBillLayoutId: defaultBillLayoutId,
      defaultBarcodeLayoutId: defaultBarcodeLayoutId,
      savedPrinterName: savedPrinterName,
      upiId: upiId,
      showDownloadBillOption: showDownloadBillOption,
      scannerEnabled: scannerEnabled,
      enableBillPreview: enableBillPreview,
    );
  }
}
