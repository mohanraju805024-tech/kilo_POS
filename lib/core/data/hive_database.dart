import 'package:hive_flutter/hive_flutter.dart';
import '../../features/product/data/models/product_model.dart';
import '../../features/shop/data/models/shop_model.dart';
import '../../features/purchases/data/models/supplier_model.dart';
import '../../features/purchases/data/models/purchase_record_model.dart';
import '../../features/settings/data/models/app_config_model.dart';
import '../../features/settings/data/models/bill_layout_model.dart';
import '../../features/settings/data/models/barcode_layout_model.dart';
import '../../features/settings/data/models/supplier_order_item_model.dart';
import '../../features/customers/data/models/customer_model.dart';
import '../../features/customers/data/models/credit_transaction_model.dart';
import '../../features/sales/data/models/sale_record_model.dart';

class HiveDatabase {
  static const String productBoxName = 'products';
  static const String shopBoxName = 'shop';
  static const String settingsBoxName = 'settings';
  static const String supplierBoxName = 'suppliers';
  static const String purchaseBoxName = 'purchases';
  static const String billLayoutBoxName = 'bill_layouts';
  static const String barcodeLayoutBoxName = 'barcode_layouts';
  static const String appConfigBoxName = 'app_config';
  static const String customerBoxName = 'customers';
  static const String creditTransactionBoxName = 'credit_transactions';
  static const String salesBoxName = 'sales';
  static const String supplierOrderBoxName = 'supplier_orders';

  static Future<void> init() async {
    await Hive.initFlutter();

    // Register Adapters
    Hive.registerAdapter(ProductModelAdapter());
    Hive.registerAdapter(ShopModelAdapter());
    Hive.registerAdapter(SupplierModelAdapter());
    Hive.registerAdapter(PurchaseRecordModelAdapter());
    Hive.registerAdapter(AppConfigModelAdapter());
    Hive.registerAdapter(BillLayoutModelAdapter());
    Hive.registerAdapter(BarcodeLayoutModelAdapter());
    Hive.registerAdapter(CustomerModelAdapter());
    Hive.registerAdapter(CreditTransactionModelAdapter());
    Hive.registerAdapter(SaleItemModelAdapter());
    Hive.registerAdapter(SaleRecordModelAdapter());
    Hive.registerAdapter(SupplierOrderItemModelAdapter());

    // Open Boxes
    await Hive.openBox<ProductModel>(productBoxName);
    await Hive.openBox<ShopModel>(shopBoxName);
    await Hive.openBox(settingsBoxName); // Generic box for simple key-value
    await Hive.openBox<SupplierModel>(supplierBoxName);
    await Hive.openBox<PurchaseRecordModel>(purchaseBoxName);
    await Hive.openBox<BillLayoutModel>(billLayoutBoxName);
    await Hive.openBox<BarcodeLayoutModel>(barcodeLayoutBoxName);
    await Hive.openBox<AppConfigModel>(appConfigBoxName);
    await Hive.openBox<CustomerModel>(customerBoxName);
    await Hive.openBox<CreditTransactionModel>(creditTransactionBoxName);
    await Hive.openBox<SaleRecordModel>(salesBoxName);
    await Hive.openBox<SupplierOrderItemModel>(supplierOrderBoxName);
  }

  static Box<ProductModel> get productBox =>
      Hive.box<ProductModel>(productBoxName);
  static Box<ShopModel> get shopBox => Hive.box<ShopModel>(shopBoxName);
  static Box get settingsBox => Hive.box(settingsBoxName);
  static Box<SupplierModel> get supplierBox =>
      Hive.box<SupplierModel>(supplierBoxName);
  static Box<PurchaseRecordModel> get purchaseBox =>
      Hive.box<PurchaseRecordModel>(purchaseBoxName);
  static Box<BillLayoutModel> get billLayoutBox =>
      Hive.box<BillLayoutModel>(billLayoutBoxName);
  static Box<BarcodeLayoutModel> get barcodeLayoutBox =>
      Hive.box<BarcodeLayoutModel>(barcodeLayoutBoxName);
  static Box<AppConfigModel> get appConfigBox =>
      Hive.box<AppConfigModel>(appConfigBoxName);
  static Box<CustomerModel> get customerBox =>
      Hive.box<CustomerModel>(customerBoxName);
  static Box<CreditTransactionModel> get creditTransactionBox =>
      Hive.box<CreditTransactionModel>(creditTransactionBoxName);
  static Box<SaleRecordModel> get salesBox =>
      Hive.box<SaleRecordModel>(salesBoxName);

  static Box<SupplierOrderItemModel> get supplierOrderBox =>
      Hive.box<SupplierOrderItemModel>(supplierOrderBoxName);

  /// Reopen all Hive boxes after restore
  /// This is needed because we close boxes before restoring backup
  static Future<void> reopenBoxes() async {
    // Check if boxes are already open
    if (Hive.isBoxOpen(productBoxName)) return;
    
    // Reopen all boxes
    await Hive.openBox<ProductModel>(productBoxName);
    await Hive.openBox<ShopModel>(shopBoxName);
    await Hive.openBox(settingsBoxName);
    await Hive.openBox<SupplierModel>(supplierBoxName);
    await Hive.openBox<PurchaseRecordModel>(purchaseBoxName);
    await Hive.openBox<BillLayoutModel>(billLayoutBoxName);
    await Hive.openBox<BarcodeLayoutModel>(barcodeLayoutBoxName);
    await Hive.openBox<AppConfigModel>(appConfigBoxName);
    await Hive.openBox<CustomerModel>(customerBoxName);
    await Hive.openBox<CreditTransactionModel>(creditTransactionBoxName);
    await Hive.openBox<SaleRecordModel>(salesBoxName);
    await Hive.openBox<SupplierOrderItemModel>(supplierOrderBoxName);
  }
}
