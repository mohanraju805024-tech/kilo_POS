import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../features/billing/presentation/pages/home_page.dart';
import '../../features/product/presentation/pages/product_list_page.dart';
import '../../features/product/presentation/pages/add_product_page.dart';
import '../../features/product/presentation/pages/edit_product_page.dart';
import '../../features/shop/presentation/pages/shop_details_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/settings/presentation/pages/inventory_alerts_page.dart';
import '../../features/settings/presentation/pages/supplier_order_page.dart';
import '../../features/settings/presentation/pages/device_management_page.dart';
import '../../features/settings/presentation/pages/layout_config_page.dart';
import '../../features/settings/presentation/pages/bill_layout_page.dart';
import '../../features/settings/presentation/pages/barcode_layout_page.dart';
import '../../features/settings/presentation/pages/security_page.dart';
import '../../features/settings/presentation/pages/upi_payment_setup_page.dart';
import '../../features/settings/presentation/pages/checkout_settings_page.dart';
import '../../features/settings/presentation/pages/camera_scanner_settings_page.dart';
import '../../features/settings/presentation/pages/restore_data_page.dart';
import '../../features/settings/presentation/pages/due_notifications_page.dart';
import '../../features/settings/presentation/bloc/backup_bloc.dart';
import '../../features/settings/presentation/bloc/notifications_bloc.dart';
import '../../features/settings/presentation/bloc/app_config_bloc.dart';
import '../../core/service_locator.dart' as di;
import '../../features/billing/presentation/pages/scanner_page.dart';
import '../../features/billing/presentation/pages/checkout_page.dart';
import '../../features/billing/presentation/pages/payment_page.dart';
import '../../features/billing/presentation/pages/checkout_success_page.dart';
import '../../features/product/domain/entities/product.dart';
import '../../features/purchases/presentation/pages/supplier_list_page.dart';
import '../../features/purchases/presentation/pages/add_supplier_page.dart';
import '../../features/purchases/presentation/pages/edit_supplier_page.dart';
import '../../features/purchases/presentation/pages/purchase_history_page.dart';
import '../../features/purchases/presentation/pages/purchase_entry_page.dart';
import '../../features/purchases/presentation/pages/credit_purchases_page.dart';
import '../../features/purchases/presentation/pages/detailed_purchase_history_page.dart';
import '../../features/purchases/presentation/pages/product_purchase_report_page.dart';
import '../../features/purchases/presentation/bloc/purchase_history_bloc.dart';
import '../../features/purchases/presentation/bloc/detailed_purchase_history_bloc.dart';
import '../../features/purchases/domain/entities/purchase_record.dart';
import '../../features/purchases/domain/entities/supplier.dart';
import '../../features/customers/presentation/pages/customer_list_page.dart';
import '../../features/customers/presentation/pages/add_customer_page.dart';
import '../../features/customers/presentation/pages/edit_customer_page.dart';
import '../../features/customers/presentation/pages/credit_management_page.dart';
import '../../features/customers/domain/entities/customer.dart';
import '../../features/sales/presentation/pages/sales_history_page.dart';
import '../../features/sales/presentation/pages/invoice_page.dart';
import '../../features/sales/domain/entities/sale_record.dart';
import '../../features/export/presentation/pages/import_export_page.dart';
import '../../features/export/presentation/pages/sales_report_page.dart';
import '../../features/sales/presentation/pages/product_analytics_page.dart';
import '../../features/settings/presentation/pages/units_management_page.dart';
import '../../features/print_barcode/presentation/pages/print_barcode_page.dart';
import '../../features/print_barcode/presentation/bloc/print_barcode_bloc.dart';
import '../../features/print_barcode/presentation/bloc/print_barcode_event.dart';

final router = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>?;
        return HomePage(
          editModeData: extra,
        );
      },
      routes: [
        GoRoute(
          path: 'scanner',
          builder: (context, state) => const ScannerPage(),
        ),
        GoRoute(
          path: 'checkout',
          builder: (context, state) {
            final extra = state.extra as Map<String, dynamic>?;
            return CheckoutPage(
              customerName: extra?['customerName'] as String?,
              customerPhone: extra?['customerPhone'] as String?,
              isCreditSale: extra?['isCreditSale'] as bool? ?? false,
              customerId: extra?['customerId'] as String?,
            );
          },
        ),
        GoRoute(
          path: 'payment',
          builder: (context, state) {
            final extra = state.extra as Map<String, dynamic>?;
            return PaymentPage(
              customerName: extra?['customerName'] as String?,
              customerPhone: extra?['customerPhone'] as String?,
              isCreditSale: extra?['isCreditSale'] as bool? ?? false,
              customerId: extra?['customerId'] as String?,
            );
          },
        ),
        GoRoute(
          path: 'success',
          builder: (context, state) {
            final extra = state.extra as Map<String, dynamic>?;
            return CheckoutSuccessPage(
              saleRecord: extra?['saleRecord'] as SaleRecord?,
              previousBalance: extra?['previousBalance'] as double?,
            );
          },
        ),
      ],
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsPage(),
      routes: [
        GoRoute(
          path: 'camera-scanner',
          builder: (context, state) => const CameraScannerSettingsPage(),
        ),
        GoRoute(
          path: 'inventory-alerts',
          builder: (context, state) => const InventoryAlertsPage(),
        ),
        GoRoute(
          path: 'supplier-orders',
          builder: (context, state) => const SupplierOrderPage(),
        ),
        GoRoute(
          path: 'due-notifications',
          builder: (context, state) => BlocProvider<NotificationsBloc>(
            create: (_) => di.sl<NotificationsBloc>(),
            child: const DueNotificationsPage(),
          ),
        ),
        GoRoute(
          path: 'device-management',
          builder: (context, state) => const DeviceManagementPage(),
        ),
        GoRoute(
          path: 'layout-config',
          builder: (context, state) => const LayoutConfigPage(),
          routes: [
            GoRoute(
              path: 'bill',
              builder: (context, state) => const BillLayoutPage(),
            ),
            GoRoute(
              path: 'barcode',
              builder: (context, state) => const BarcodeLayoutPage(),
            ),
          ],
        ),
        GoRoute(
          path: 'suppliers',
          builder: (context, state) => const SupplierListPage(),
          routes: [
            GoRoute(
              path: 'add',
              builder: (context, state) => const AddSupplierPage(),
            ),
            GoRoute(
              path: 'edit/:id',
              builder: (context, state) {
                final supplier = state.extra as Supplier?;
                return EditSupplierPage(supplier: supplier);
              },
            ),
            GoRoute(
              path: 'credit',
              builder: (context, state) {
                // Navigate to supplier list - credit view is handled within the page
                return const SupplierListPage();
              },
            ),
          ],
        ),
        GoRoute(
          path: 'customers',
          builder: (context, state) => const CustomerListPage(),
          routes: [
            GoRoute(
              path: 'add',
              builder: (context, state) => const AddCustomerPage(),
            ),
            GoRoute(
              path: 'edit/:id',
              builder: (context, state) {
                final customer = state.extra as Customer?;
                return EditCustomerPage(customer: customer);
              },
            ),
          ],
        ),
        GoRoute(
          path: 'purchases',
          builder: (context, state) => const PurchaseHistoryPage(),
          routes: [
            GoRoute(
              path: 'new',
              builder: (context, state) => const PurchaseEntryPage(),
            ),
            GoRoute(
              path: 'edit/:id',
              builder: (context, state) {
                final purchase = state.extra as PurchaseRecord?;
                return PurchaseEntryPage(existingPurchase: purchase);
              },
            ),
            GoRoute(
              path: 'credit',
              builder: (context, state) => BlocProvider(
                create: (_) => di.sl<PurchaseHistoryBloc>(),
                child: const CreditPurchasesPage(),
              ),
            ),
            GoRoute(
              path: 'detailed-history',
              builder: (context, state) {
                final productQuery = state.extra as String?;
                return BlocProvider(
                  create: (_) => di.sl<DetailedPurchaseHistoryBloc>(),
                  child: DetailedPurchaseHistoryPage(
                    initialProductQuery: productQuery,
                  ),
                );
              },
            ),
            GoRoute(
              path: 'product-report',
              builder: (context, state) => const ProductPurchaseReportPage(),
            ),
          ],
        ),
        GoRoute(
          path: 'sales',
          builder: (context, state) => const SalesHistoryPage(),
          routes: [
            GoRoute(
              path: 'invoice',
              builder: (context, state) {
                final sale = state.extra as SaleRecord?;
                if (sale == null) {
                  return const SalesHistoryPage();
                }
                return InvoicePage(sale: sale);
              },
            ),
            GoRoute(
              path: 'edit/:id',
              builder: (context, state) {
                final sale = state.extra as SaleRecord?;
                if (sale == null) {
                  return const SalesHistoryPage();
                }
                return InvoicePage(sale: sale);
              },
            ),
          ],
        ),
        GoRoute(
          path: 'security',
          builder: (context, state) => const SecurityPage(),
        ),
        GoRoute(
          path: 'restore-data',
          builder: (context, state) => MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => di.sl<BackupBloc>()),
              BlocProvider(create: (_) => di.sl<AppConfigBloc>()),
            ],
            child: const RestoreDataPage(),
          ),
        ),
        GoRoute(
          path: 'upi-payment',
          builder: (context, state) => const UpiPaymentSetupPage(),
        ),
        GoRoute(
          path: 'checkout-settings',
          builder: (context, state) => const CheckoutSettingsPage(),
        ),
        GoRoute(
          path: 'units',
          builder: (context, state) => const UnitsManagementPage(),
        ),
        GoRoute(
          path: 'import-export',
          builder: (context, state) => const ImportExportPage(),
        ),
        GoRoute(
          path: 'sales-report',
          builder: (context, state) => const SalesReportPage(),
        ),
        GoRoute(
          path: 'product-analytics',
          builder: (context, state) => const ProductAnalyticsPage(),
        ),
        GoRoute(
          path: 'credit-management',
          builder: (context, state) {
            // Get customerId from query parameters for navigation from notifications
            final customerId = state.uri.queryParameters['customerId'];
            return CreditManagementPage(initialCustomerId: customerId);
          },
        ),
      ],
    ),
    GoRoute(
      path: '/products',
      builder: (context, state) => const ProductListPage(),
      routes: [
        GoRoute(
          path: 'add',
          builder: (context, state) => const AddProductPage(),
        ),
        GoRoute(
          path: 'edit/:id',
          builder: (context, state) {
            final product = state.extra as Product?;
            if (product == null) {
              // If we land here without extra (e.g. deep link), go back to products for now.
              return const ProductListPage();
            }
            return EditProductPage(product: product);
          },
        ),
      ],
    ),
    GoRoute(
      path: '/shop',
      builder: (context, state) => const ShopDetailsPage(),
    ),
    GoRoute(
      path: '/print-barcodes',
      builder: (context, state) => BlocProvider(
        create: (_) => di.sl<PrintBarcodeBloc>()..add(LoadProductsEvent()),
        child: const PrintBarcodePage(),
      ),
    ),
    // Direct route for /purchases/new
    GoRoute(
      path: '/purchases/new',
      builder: (context, state) => const PurchaseEntryPage(),
    ),
  ],
);
