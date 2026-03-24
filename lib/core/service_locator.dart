import 'package:get_it/get_it.dart';
import '../../features/product/data/repositories/product_repository_impl.dart';
import '../../features/product/domain/repositories/product_repository.dart';
import '../../features/product/domain/usecases/product_usecases.dart';
import '../../features/product/presentation/bloc/product_bloc.dart';
import '../../features/shop/data/repositories/shop_repository_impl.dart';
import '../../features/shop/domain/repositories/shop_repository.dart';
import '../../features/shop/domain/usecases/shop_usecases.dart';
import '../../features/shop/presentation/bloc/shop_bloc.dart';
import '../../features/settings/data/repositories/printer_repository_impl.dart';
import '../../features/settings/domain/repositories/printer_repository.dart';
import '../../features/settings/presentation/bloc/printer_bloc.dart';
import '../../features/settings/data/repositories/app_config_repository_impl.dart';
import '../../features/settings/domain/repositories/app_config_repository.dart';
import '../../features/settings/domain/usecases/app_config_usecases.dart';
import '../../features/settings/presentation/bloc/app_config_bloc.dart';
import '../../features/settings/presentation/bloc/inventory_alert_cubit.dart';
import '../../features/settings/presentation/bloc/backup_bloc.dart';
import '../../features/settings/presentation/bloc/notifications_bloc.dart';
import '../../features/purchases/data/repositories/supplier_repository_impl.dart';
import '../../features/purchases/domain/repositories/supplier_repository.dart';
import '../../features/purchases/domain/usecases/supplier_usecases.dart';
import '../../features/purchases/data/repositories/purchase_repository_impl.dart';
import '../../features/purchases/domain/repositories/purchase_repository.dart';
import '../../features/purchases/domain/usecases/purchase_usecases.dart';
import '../../features/purchases/domain/usecases/detailed_purchase_history_usecase.dart';
import '../../features/purchases/presentation/bloc/supplier_bloc.dart';
import '../../features/purchases/presentation/bloc/purchase_entry_cubit.dart';
import '../../features/purchases/presentation/bloc/purchase_history_bloc.dart';
import '../../features/purchases/presentation/bloc/detailed_purchase_history_bloc.dart';
import '../../features/customers/data/repositories/customer_repository_impl.dart';
import '../../features/customers/domain/repositories/customer_repository.dart';
import '../../features/customers/domain/usecases/customer_usecases.dart';
import '../../features/customers/presentation/bloc/customer_bloc.dart';
import '../../features/customers/data/repositories/credit_repository_impl.dart';
import '../../features/customers/domain/repositories/credit_repository.dart';
import '../../features/customers/domain/usecases/credit_usecases.dart';
import '../../features/customers/presentation/bloc/credit_bloc.dart';
import '../../features/sales/data/repositories/sales_repository_impl.dart';
import '../../features/sales/domain/repositories/sales_repository.dart';
import '../../features/sales/domain/usecases/sales_usecases.dart';
import '../../features/sales/presentation/bloc/sales_history_bloc.dart';
import '../../features/export/domain/usecases/export_usecases.dart';
import '../../features/export/domain/usecases/pdf_usecases.dart';
import '../../features/export/presentation/bloc/export_bloc.dart';
import '../../features/print_barcode/presentation/bloc/print_barcode_bloc.dart';
import 'data/hive_database.dart';
import 'service/local_notification_service.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // Core - Notifications
  sl.registerLazySingleton(() => LocalNotificationService());

  // Features - Product
  // Bloc
  sl.registerFactory(
    () => ProductBloc(
      getProductsUseCase: sl(),
      addProductUseCase: sl(),
      updateProductUseCase: sl(),
      deleteProductUseCase: sl(),
      adjustProductStockUseCase: sl(),
    ),
  );

  sl.registerFactory(
    () => ShopBloc(
      getShopUseCase: sl(),
      updateShopUseCase: sl(),
    ),
  );

  sl.registerFactory(
    () => PrinterBloc(
      repository: sl(),
    ),
  );

  // Features - Settings / App Config
  sl.registerFactory(
    () => AppConfigBloc(
      getAppConfigUseCase: sl(),
      getBillLayoutsUseCase: sl(),
      getBarcodeLayoutsUseCase: sl(),
      saveBillLayoutUseCase: sl(),
      deleteBillLayoutUseCase: sl(),
      saveBarcodeLayoutUseCase: sl(),
      deleteBarcodeLayoutUseCase: sl(),
      validatePasswordUseCase: sl(),
      setPasswordUseCase: sl(),
      updatePrinterNameUseCase: sl(),
      setUpiIdUseCase: sl(),
      getUpiIdUseCase: sl(),
      setShowDownloadBillOptionUseCase: sl(),
      getShowDownloadBillOptionUseCase: sl(),
      setScannerEnabledUseCase: sl(),
      getScannerEnabledUseCase: sl(),
      setEnableBillPreviewUseCase: sl(),
      getEnableBillPreviewUseCase: sl(),
    ),
  );

  sl.registerFactory(
    () => InventoryAlertCubit(
      getLowStockProductsUseCase: sl(),
    ),
  );

  // Features - Purchases
  sl.registerFactory(
    () => SupplierBloc(
      getSuppliersUseCase: sl(),
      addSupplierUseCase: sl(),
      updateSupplierUseCase: sl(),
      deleteSupplierUseCase: sl(),
      updateSupplierCreditBalanceUseCase: sl(),
    ),
  );

  // Features - Customers
  sl.registerFactory(
    () => CustomerBloc(
      getCustomersUseCase: sl(),
      addCustomerUseCase: sl(),
      updateCustomerUseCase: sl(),
      deleteCustomerUseCase: sl(),
    ),
  );

  sl.registerFactory(() => PurchaseEntryCubit());

  sl.registerFactory(
    () => PurchaseHistoryBloc(
      getPurchasesUseCase: sl(),
      getPurchasesByDateRangeUseCase: sl(),
      savePurchaseUseCase: sl(),
      updatePurchaseUseCase: sl(),
      deletePurchaseUseCase: sl(),
    ),
  );

  sl.registerFactory(
    () => DetailedPurchaseHistoryBloc(
      searchPurchaseUseCase: sl(),
    ),
  );

  // Use cases
  sl.registerLazySingleton(() => GetProductsUseCase(sl()));
  sl.registerLazySingleton(() => AddProductUseCase(sl()));
  sl.registerLazySingleton(() => UpdateProductUseCase(sl()));
  sl.registerLazySingleton(() => DeleteProductUseCase(sl()));
  sl.registerLazySingleton(() => GetProductByBarcodeUseCase(sl()));
  sl.registerLazySingleton(() => AdjustProductStockUseCase(sl()));

  // Repository
  sl.registerLazySingleton<ProductRepository>(
    () => ProductRepositoryImpl(),
  );

  // Features - Shop
  // Use cases
  sl.registerLazySingleton(() => GetShopUseCase(sl()));
  sl.registerLazySingleton(() => UpdateShopUseCase(sl()));

  // Repository
  sl.registerLazySingleton<ShopRepository>(
    () => ShopRepositoryImpl(),
  );

  // Features - Settings / Printer
  sl.registerLazySingleton<PrinterRepository>(
    () => PrinterRepositoryImpl(),
  );

  // Features - Settings / App Config
  sl.registerLazySingleton<AppConfigRepository>(
    () => AppConfigRepositoryImpl(),
  );

  // Use cases - App Config
  sl.registerLazySingleton(() => GetAppConfigUseCase(sl()));
  sl.registerLazySingleton(() => GetBillLayoutsUseCase(sl()));
  sl.registerLazySingleton(() => GetBarcodeLayoutsUseCase(sl()));
  sl.registerLazySingleton(() => SaveBillLayoutUseCase(sl()));
  sl.registerLazySingleton(() => DeleteBillLayoutUseCase(sl()));
  sl.registerLazySingleton(() => SaveBarcodeLayoutUseCase(sl()));
  sl.registerLazySingleton(() => DeleteBarcodeLayoutUseCase(sl()));
  sl.registerLazySingleton(() => ValidatePasswordUseCase(sl()));
  sl.registerLazySingleton(() => SetPasswordUseCase(sl()));
  sl.registerLazySingleton(() => UpdatePrinterNameUseCase(sl()));
  sl.registerLazySingleton(() => GetPrinterNameUseCase(sl()));
  sl.registerLazySingleton(() => SetUpiIdUseCase(sl()));
  sl.registerLazySingleton(() => GetUpiIdUseCase(sl()));
  sl.registerLazySingleton(() => SetShowDownloadBillOptionUseCase(sl()));
  sl.registerLazySingleton(() => GetShowDownloadBillOptionUseCase(sl()));
  sl.registerLazySingleton(() => SetScannerEnabledUseCase(sl()));
  sl.registerLazySingleton(() => GetScannerEnabledUseCase(sl()));
  sl.registerLazySingleton(() => SetEnableBillPreviewUseCase(sl()));
  sl.registerLazySingleton(() => GetEnableBillPreviewUseCase(sl()));

  // Use cases - Product (Inventory)
  sl.registerLazySingleton(() => GetLowStockProductsUseCase(sl()));

  // Features - Purchases
  // Supplier Use cases
  sl.registerLazySingleton(() => GetSuppliersUseCase(sl()));
  sl.registerLazySingleton(() => AddSupplierUseCase(sl()));
  sl.registerLazySingleton(() => UpdateSupplierUseCase(sl()));
  sl.registerLazySingleton(() => DeleteSupplierUseCase(sl()));
  sl.registerLazySingleton(() => UpdateSupplierCreditBalanceUseCase(sl()));

  // Purchase Use cases
  sl.registerLazySingleton(() => GetPurchasesUseCase(sl()));
  sl.registerLazySingleton(() => GetPurchasesByDateRangeUseCase(sl()));
  sl.registerLazySingleton(() => GetPurchaseByIdUseCase(sl()));
  sl.registerLazySingleton(() => SavePurchaseUseCase(sl()));
  sl.registerLazySingleton(() => UpdatePurchaseUseCase(sl()));
  sl.registerLazySingleton(() => DeletePurchaseUseCase(sl()));
  sl.registerLazySingleton(() => DetailedPurchaseHistoryUseCase(sl()));

  // Repositories
  sl.registerLazySingleton<SupplierRepository>(
    () => SupplierRepositoryImpl(),
  );
  sl.registerLazySingleton<PurchaseRepository>(
    () => PurchaseRepositoryImpl(supplierRepository: sl()),
  );

  // Features - Customers
  sl.registerLazySingleton<CustomerRepository>(
    () => CustomerRepositoryImpl(),
  );

  // Customer Use cases
  sl.registerLazySingleton(() => GetCustomersUseCase(sl()));
  sl.registerLazySingleton(() => AddCustomerUseCase(sl()));
  sl.registerLazySingleton(() => UpdateCustomerUseCase(sl()));
  sl.registerLazySingleton(() => DeleteCustomerUseCase(sl()));

  // Features - Credit Management
  sl.registerLazySingleton<CreditRepository>(
    () => CreditRepositoryImpl(),
  );

  // Credit Use cases
  sl.registerLazySingleton(() => GetCustomersWithCredit(sl()));
  sl.registerLazySingleton(() => GetCreditTransactions(sl()));
  sl.registerLazySingleton(() => ProcessCreditSale(sl()));
  sl.registerLazySingleton(() => RecordCreditPayment(sl()));
  sl.registerLazySingleton(() => RecordCreditBill(sl()));
  sl.registerLazySingleton(() => GetCustomerById(sl()));

  // Credit BLoC
  sl.registerFactory(
    () => CreditBloc(
      getCustomersWithCredit: sl(),
      getCreditTransactions: sl(),
      processCreditSale: sl(),
      recordCreditPayment: sl(),
      recordCreditBill: sl(),
      getCustomerById: sl(),
      updateCustomerUseCase: sl(),
    ),
  );

  // Features - Sales
  sl.registerFactory(
    () => SalesHistoryBloc(
      getSales: sl(),
      deleteSale: sl(),
    ),
  );

  // Sales Use cases
  sl.registerLazySingleton(() => GetSales(sl()));
  sl.registerLazySingleton(() => GetSaleById(sl()));
  sl.registerLazySingleton(() => SaveSale(sl()));
  sl.registerLazySingleton(() => UpdateSale(sl()));
  sl.registerLazySingleton(() => DeleteSale(sl()));

  // Sales Repository
  sl.registerLazySingleton<SalesRepository>(
    () => SalesRepositoryImpl(HiveDatabase.salesBox),
  );

  // Features - Export
  // Use cases
  sl.registerLazySingleton(() => ExportProductsUseCase());
  sl.registerLazySingleton(() => ExportCustomersUseCase());
  sl.registerLazySingleton(() => GenerateSampleProductExcelUseCase());
  sl.registerLazySingleton(() => GenerateSampleCustomerExcelUseCase());
  sl.registerLazySingleton(() => ImportProductsUseCase());
  sl.registerLazySingleton(() => ImportCustomersUseCase());
  sl.registerLazySingleton(() => GenerateBillPdfUseCase());
  sl.registerLazySingleton(() => GenerateSalesReportPdfUseCase());
  sl.registerLazySingleton(() => ShareBillPdfUseCase());
  
  // Features - Settings / Backup
  sl.registerFactory(
    () => BackupBloc(),
  );

  // Features - Settings / Notifications
  sl.registerFactory(
    () => NotificationsBloc(),
  );

  // Features - Export
  sl.registerFactory(
    () => ExportBloc(
      exportProductsUseCase: sl(),
      exportCustomersUseCase: sl(),
      generateSampleProductExcelUseCase: sl(),
      generateSampleCustomerExcelUseCase: sl(),
      importProductsUseCase: sl(),
      importCustomersUseCase: sl(),
      generateBillPdfUseCase: sl(),
      generateSalesReportPdfUseCase: sl(),
      shareBillPdfUseCase: sl(),
    ),
  );

  // Features - Print Barcode
  sl.registerFactory(
    () => PrintBarcodeBloc(
      productRepository: sl(),
    ),
  );
}
