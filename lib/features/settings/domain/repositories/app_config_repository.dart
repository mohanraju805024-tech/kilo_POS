import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failure.dart';
import '../entities/app_config.dart';
import '../entities/bill_layout.dart';
import '../entities/barcode_layout.dart';

abstract class AppConfigRepository {
  // Bill Layouts
  Future<Either<Failure, List<BillLayout>>> getBillLayouts();
  Future<Either<Failure, void>> saveBillLayout(BillLayout layout);
  Future<Either<Failure, void>> deleteBillLayout(String id);
  Future<Either<Failure, BillLayout?>> getDefaultBillLayout();

  // Barcode Layouts
  Future<Either<Failure, List<BarcodeLayout>>> getBarcodeLayouts();
  Future<Either<Failure, void>> saveBarcodeLayout(BarcodeLayout layout);
  Future<Either<Failure, void>> deleteBarcodeLayout(String id);
  Future<Either<Failure, BarcodeLayout?>> getDefaultBarcodeLayout();

  // App Config
  Future<Either<Failure, AppConfig>> getAppConfig();
  Future<Either<Failure, void>> saveAppConfig(AppConfig config);

  // Password
  Future<Either<Failure, bool>> validatePassword(String password, [String defaultPassword = '3543']);
  Future<Either<Failure, void>> setPassword(String password);

  // Printer Naming
  Future<Either<Failure, void>> updatePrinterName(String name);
  Future<Either<Failure, String?>> getPrinterName();

  // UPI ID
  Future<Either<Failure, void>> setUpiId(String upiId);
  Future<Either<Failure, String?>> getUpiId();

  // Checkout Settings
  Future<Either<Failure, void>> setShowDownloadBillOption(bool show);
  Future<Either<Failure, bool>> getShowDownloadBillOption();

  // Scanner Settings
  Future<Either<Failure, void>> setScannerEnabled(bool enabled);
  Future<Either<Failure, bool>> getScannerEnabled();

  // Bill Preview Settings
  Future<Either<Failure, void>> setEnableBillPreview(bool enabled);
  Future<Either<Failure, bool>> getEnableBillPreview();
}
