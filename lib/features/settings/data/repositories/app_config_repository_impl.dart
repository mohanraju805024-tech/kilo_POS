import 'package:fpdart/fpdart.dart';
import '../../../../core/data/hive_database.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/utils/password_utils.dart';
import '../../domain/entities/app_config.dart';
import '../../domain/entities/bill_layout.dart';
import '../../domain/entities/barcode_layout.dart';
import '../../domain/repositories/app_config_repository.dart';
import '../models/app_config_model.dart';
import '../models/bill_layout_model.dart';
import '../models/barcode_layout_model.dart';

class AppConfigRepositoryImpl implements AppConfigRepository {
  static const String _appConfigKey = 'app_config';

  // Bill Layouts
  @override
  Future<Either<Failure, List<BillLayout>>> getBillLayouts() async {
    try {
      final box = HiveDatabase.billLayoutBox;
      final layouts = box.values.map((e) => e.toEntity()).toList();
      return Right(layouts);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> saveBillLayout(BillLayout layout) async {
    try {
      final box = HiveDatabase.billLayoutBox;
      final model = BillLayoutModel.fromEntity(layout);
      
      // If this layout is set as default, clear other defaults
      if (layout.isDefault) {
        for (var key in box.keys) {
          final existing = box.get(key);
          if (existing != null && existing.id != layout.id && existing.isDefault) {
            final updated = BillLayoutModel(
              id: existing.id,
              name: existing.name,
              headerText: existing.headerText,
              footerText: existing.footerText,
              showLogo: existing.showLogo,
              paperWidth: existing.paperWidth,
              isDefault: false,
            );
            await box.put(key, updated);
          }
        }
      }
      
      await box.put(layout.id, model);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteBillLayout(String id) async {
    try {
      final box = HiveDatabase.billLayoutBox;
      await box.delete(id);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, BillLayout?>> getDefaultBillLayout() async {
    try {
      final box = HiveDatabase.billLayoutBox;
      final defaultLayout = box.values.where((e) => e.isDefault).firstOrNull;
      return Right(defaultLayout?.toEntity());
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  // Barcode Layouts
  @override
  Future<Either<Failure, List<BarcodeLayout>>> getBarcodeLayouts() async {
    try {
      final box = HiveDatabase.barcodeLayoutBox;
      final layouts = box.values.map((e) => e.toEntity()).toList();
      return Right(layouts);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> saveBarcodeLayout(BarcodeLayout layout) async {
    try {
      final box = HiveDatabase.barcodeLayoutBox;
      final model = BarcodeLayoutModel.fromEntity(layout);
      
      // If this layout is set as default, clear other defaults
      if (layout.isDefault) {
        for (var key in box.keys) {
          final existing = box.get(key);
          if (existing != null && existing.id != layout.id && existing.isDefault) {
            final updated = BarcodeLayoutModel(
              id: existing.id,
              name: existing.name,
              barcodeType: existing.barcodeType,
              includePrice: existing.includePrice,
              includeName: existing.includeName,
              labelSize: existing.labelSize,
              stickerWidth: existing.stickerWidth,
              stickerHeight: existing.stickerHeight,
              stickerLayoutTemplate: existing.stickerLayoutTemplate,
              isDefault: false,
            );
            await box.put(key, updated);
          }
        }
      }
      
      await box.put(layout.id, model);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteBarcodeLayout(String id) async {
    try {
      final box = HiveDatabase.barcodeLayoutBox;
      await box.delete(id);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, BarcodeLayout?>> getDefaultBarcodeLayout() async {
    try {
      final box = HiveDatabase.barcodeLayoutBox;
      final defaultLayout = box.values.where((e) => e.isDefault).firstOrNull;
      return Right(defaultLayout?.toEntity());
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  // App Config
  @override
  Future<Either<Failure, AppConfig>> getAppConfig() async {
    try {
      final box = HiveDatabase.appConfigBox;
      final config = box.get(_appConfigKey);
      if (config != null) {
        return Right(config.toEntity());
      }
      return const Right(AppConfig());
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> saveAppConfig(AppConfig config) async {
    try {
      final box = HiveDatabase.appConfigBox;
      final model = AppConfigModel.fromEntity(config);
      await box.put(_appConfigKey, model);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  // Password
  @override
  Future<Either<Failure, bool>> validatePassword(String password, [String defaultPassword = '3543']) async {
    try {
      // Trim whitespace from password to prevent verification failures
      final trimmedPassword = password.trim();
      
      final box = HiveDatabase.appConfigBox;
      final config = box.get(_appConfigKey);
      
      // Check if custom password is set
      if (config != null && config.adminPassword != null && config.adminPassword!.isNotEmpty) {
        // Use hashed password comparison
        final isValid = PasswordUtils.verifyPassword(trimmedPassword, config.adminPassword!);
        return Right(isValid);
      }
      
      // No custom password set - check against default password
      return Right(trimmedPassword == defaultPassword);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> setPassword(String password) async {
    try {
      // Trim whitespace from password before storing
      final trimmedPassword = password.trim();
      
      final box = HiveDatabase.appConfigBox;
      final existing = box.get(_appConfigKey);
      // Hash the password before storing
      final hashedPassword = PasswordUtils.hashPassword(trimmedPassword);
      final model = AppConfigModel(
        adminPassword: hashedPassword,
        defaultBillLayoutId: existing?.defaultBillLayoutId,
        defaultBarcodeLayoutId: existing?.defaultBarcodeLayoutId,
        savedPrinterName: existing?.savedPrinterName,
      );
      await box.put(_appConfigKey, model);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  // Printer Naming
  @override
  Future<Either<Failure, void>> updatePrinterName(String name) async {
    try {
      final box = HiveDatabase.appConfigBox;
      final existing = box.get(_appConfigKey);
      final model = AppConfigModel(
        adminPassword: existing?.adminPassword,
        defaultBillLayoutId: existing?.defaultBillLayoutId,
        defaultBarcodeLayoutId: existing?.defaultBarcodeLayoutId,
        savedPrinterName: name,
      );
      await box.put(_appConfigKey, model);
      
      // Also update in the generic settings box for printer bloc
      await HiveDatabase.settingsBox.put('printer_name', name);
      
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String?>> getPrinterName() async {
    try {
      final box = HiveDatabase.appConfigBox;
      final config = box.get(_appConfigKey);
      return Right(config?.savedPrinterName);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  // UPI ID
  @override
  Future<Either<Failure, void>> setUpiId(String upiId) async {
    try {
      final box = HiveDatabase.appConfigBox;
      final existing = box.get(_appConfigKey);
      final model = AppConfigModel(
        adminPassword: existing?.adminPassword,
        defaultBillLayoutId: existing?.defaultBillLayoutId,
        defaultBarcodeLayoutId: existing?.defaultBarcodeLayoutId,
        savedPrinterName: existing?.savedPrinterName,
        upiId: upiId,
        showDownloadBillOption: existing?.showDownloadBillOption ?? false,
      );
      await box.put(_appConfigKey, model);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String?>> getUpiId() async {
    try {
      final box = HiveDatabase.appConfigBox;
      final config = box.get(_appConfigKey);
      return Right(config?.upiId);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  // Checkout Settings
  @override
  Future<Either<Failure, void>> setShowDownloadBillOption(bool show) async {
    try {
      final box = HiveDatabase.appConfigBox;
      final existing = box.get(_appConfigKey);
      final model = AppConfigModel(
        adminPassword: existing?.adminPassword,
        defaultBillLayoutId: existing?.defaultBillLayoutId,
        defaultBarcodeLayoutId: existing?.defaultBarcodeLayoutId,
        savedPrinterName: existing?.savedPrinterName,
        upiId: existing?.upiId,
        showDownloadBillOption: show,
      );
      await box.put(_appConfigKey, model);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> getShowDownloadBillOption() async {
    try {
      final box = HiveDatabase.appConfigBox;
      final config = box.get(_appConfigKey);
      return Right(config?.showDownloadBillOption ?? false);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  // Scanner Settings
  @override
  Future<Either<Failure, void>> setScannerEnabled(bool enabled) async {
    try {
      final box = HiveDatabase.appConfigBox;
      final existing = box.get(_appConfigKey);
      final model = AppConfigModel(
        adminPassword: existing?.adminPassword,
        defaultBillLayoutId: existing?.defaultBillLayoutId,
        defaultBarcodeLayoutId: existing?.defaultBarcodeLayoutId,
        savedPrinterName: existing?.savedPrinterName,
        upiId: existing?.upiId,
        showDownloadBillOption: existing?.showDownloadBillOption ?? false,
        scannerEnabled: enabled,
      );
      await box.put(_appConfigKey, model);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> getScannerEnabled() async {
    try {
      final box = HiveDatabase.appConfigBox;
      final config = box.get(_appConfigKey);
      return Right(config?.scannerEnabled ?? true);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  // Bill Preview Settings
  @override
  Future<Either<Failure, void>> setEnableBillPreview(bool enabled) async {
    try {
      final box = HiveDatabase.appConfigBox;
      final existing = box.get(_appConfigKey);
      final model = AppConfigModel(
        adminPassword: existing?.adminPassword,
        defaultBillLayoutId: existing?.defaultBillLayoutId,
        defaultBarcodeLayoutId: existing?.defaultBarcodeLayoutId,
        savedPrinterName: existing?.savedPrinterName,
        upiId: existing?.upiId,
        showDownloadBillOption: existing?.showDownloadBillOption ?? false,
        scannerEnabled: existing?.scannerEnabled ?? true,
        enableBillPreview: enabled,
      );
      await box.put(_appConfigKey, model);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> getEnableBillPreview() async {
    try {
      final box = HiveDatabase.appConfigBox;
      final config = box.get(_appConfigKey);
      return Right(config?.enableBillPreview ?? false);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}
