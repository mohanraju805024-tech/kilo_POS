import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/app_config.dart';
import '../entities/bill_layout.dart';
import '../entities/barcode_layout.dart';
import '../repositories/app_config_repository.dart';

// Bill Layout Use Cases
class GetBillLayoutsUseCase implements UseCase<List<BillLayout>, NoParams> {
  final AppConfigRepository repository;

  GetBillLayoutsUseCase(this.repository);

  @override
  Future<Either<Failure, List<BillLayout>>> call(NoParams params) {
    return repository.getBillLayouts();
  }
}

class SaveBillLayoutUseCase implements UseCase<void, BillLayout> {
  final AppConfigRepository repository;

  SaveBillLayoutUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(BillLayout params) {
    return repository.saveBillLayout(params);
  }
}

class DeleteBillLayoutUseCase implements UseCase<void, String> {
  final AppConfigRepository repository;

  DeleteBillLayoutUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String params) {
    return repository.deleteBillLayout(params);
  }
}

// Barcode Layout Use Cases
class GetBarcodeLayoutsUseCase implements UseCase<List<BarcodeLayout>, NoParams> {
  final AppConfigRepository repository;

  GetBarcodeLayoutsUseCase(this.repository);

  @override
  Future<Either<Failure, List<BarcodeLayout>>> call(NoParams params) {
    return repository.getBarcodeLayouts();
  }
}

class SaveBarcodeLayoutUseCase implements UseCase<void, BarcodeLayout> {
  final AppConfigRepository repository;

  SaveBarcodeLayoutUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(BarcodeLayout params) {
    return repository.saveBarcodeLayout(params);
  }
}

class DeleteBarcodeLayoutUseCase implements UseCase<void, String> {
  final AppConfigRepository repository;

  DeleteBarcodeLayoutUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String params) {
    return repository.deleteBarcodeLayout(params);
  }
}

// App Config Use Cases
class GetAppConfigUseCase implements UseCase<AppConfig, NoParams> {
  final AppConfigRepository repository;

  GetAppConfigUseCase(this.repository);

  @override
  Future<Either<Failure, AppConfig>> call(NoParams params) {
    return repository.getAppConfig();
  }
}

class SaveAppConfigUseCase implements UseCase<void, AppConfig> {
  final AppConfigRepository repository;

  SaveAppConfigUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(AppConfig params) {
    return repository.saveAppConfig(params);
  }
}

// Password Use Cases
class ValidatePasswordParams {
  final String password;
  final String defaultPassword;

  const ValidatePasswordParams({
    required this.password,
    this.defaultPassword = 'admin', // First launch trigger password
  });
}

class ValidatePasswordUseCase implements UseCase<bool, ValidatePasswordParams> {
  final AppConfigRepository repository;

  ValidatePasswordUseCase(this.repository);

  @override
  Future<Either<Failure, bool>> call(ValidatePasswordParams params) {
    return repository.validatePassword(params.password, params.defaultPassword);
  }
}

class SetPasswordUseCase implements UseCase<void, String> {
  final AppConfigRepository repository;

  SetPasswordUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String params) {
    return repository.setPassword(params);
  }
}

// Printer Naming Use Cases
class UpdatePrinterNameUseCase implements UseCase<void, String> {
  final AppConfigRepository repository;

  UpdatePrinterNameUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String params) {
    return repository.updatePrinterName(params);
  }
}

class GetPrinterNameUseCase implements UseCase<String?, NoParams> {
  final AppConfigRepository repository;

  GetPrinterNameUseCase(this.repository);

  @override
  Future<Either<Failure, String?>> call(NoParams params) {
    return repository.getPrinterName();
  }
}

// UPI Use Cases
class SetUpiIdUseCase implements UseCase<void, String> {
  final AppConfigRepository repository;

  SetUpiIdUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String params) {
    return repository.setUpiId(params);
  }
}

class GetUpiIdUseCase implements UseCase<String?, NoParams> {
  final AppConfigRepository repository;

  GetUpiIdUseCase(this.repository);

  @override
  Future<Either<Failure, String?>> call(NoParams params) {
    return repository.getUpiId();
  }
}

// Checkout Settings Use Cases
class SetShowDownloadBillOptionUseCase implements UseCase<void, bool> {
  final AppConfigRepository repository;

  SetShowDownloadBillOptionUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(bool params) {
    return repository.setShowDownloadBillOption(params);
  }
}

class GetShowDownloadBillOptionUseCase implements UseCase<bool, NoParams> {
  final AppConfigRepository repository;

  GetShowDownloadBillOptionUseCase(this.repository);

  @override
  Future<Either<Failure, bool>> call(NoParams params) {
    return repository.getShowDownloadBillOption();
  }
}

// Scanner Settings Use Cases
class SetScannerEnabledUseCase implements UseCase<void, bool> {
  final AppConfigRepository repository;

  SetScannerEnabledUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(bool params) {
    return repository.setScannerEnabled(params);
  }
}

class GetScannerEnabledUseCase implements UseCase<bool, NoParams> {
  final AppConfigRepository repository;

  GetScannerEnabledUseCase(this.repository);

  @override
  Future<Either<Failure, bool>> call(NoParams params) {
    return repository.getScannerEnabled();
  }
}

// Bill Preview Settings Use Cases
class SetEnableBillPreviewUseCase implements UseCase<void, bool> {
  final AppConfigRepository repository;

  SetEnableBillPreviewUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(bool params) {
    return repository.setEnableBillPreview(params);
  }
}

class GetEnableBillPreviewUseCase implements UseCase<bool, NoParams> {
  final AppConfigRepository repository;

  GetEnableBillPreviewUseCase(this.repository);

  @override
  Future<Either<Failure, bool>> call(NoParams params) {
    return repository.getEnableBillPreview();
  }
}
