import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'config/routes/app_routes.dart';
import 'core/data/hive_database.dart';
import 'core/data/backup_service.dart';
import 'core/service_locator.dart' as di;
import 'core/service/local_notification_service.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/file_utils.dart';
import 'features/billing/presentation/bloc/billing_bloc.dart';
import 'features/billing/presentation/bloc/billing_mode_cubit.dart';
import 'features/product/presentation/bloc/product_bloc.dart';
import 'features/shop/presentation/bloc/shop_bloc.dart';
import 'features/settings/presentation/bloc/printer_bloc.dart';
import 'features/settings/presentation/bloc/printer_event.dart';
import 'features/settings/presentation/bloc/app_config_bloc.dart';
import 'features/settings/presentation/bloc/inventory_alert_cubit.dart';
import 'features/purchases/presentation/bloc/supplier_bloc.dart';
import 'features/purchases/presentation/bloc/purchase_entry_cubit.dart';
import 'features/purchases/presentation/bloc/purchase_history_bloc.dart';
import 'features/customers/presentation/bloc/customer_bloc.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Hive database
  await HiveDatabase.init();
  
  // Initialize Local Notification Service
  await LocalNotificationService().initialize();
  
  // CRITICAL: Request storage permission at startup (mobile only)
  // This is required for auto-backup and exports to work
  // Skip on web - dart:io is not supported on web platform
  if (!kIsWeb) {
    await _requestStoragePermissionAtStartup();
  }
  
  await di.init();
  runApp(const MyApp());
}

/// Request storage permission at app startup
/// This is critical for auto-backup to work when app is closed
Future<void> _requestStoragePermissionAtStartup() async {
  try {
    // Check current permission status
    final hasPermission = await FileUtils.isManageExternalStorageGranted();
    
    if (!hasPermission) {
      // Request permission
      final result = await FileUtils.requestStoragePermission();
      
      result.fold(
        (failure) {
          // Permission denied - log but don't block app startup
          debugPrint('Storage permission at startup: ${failure.message}');
        },
        (granted) {
          if (granted) {
            debugPrint('Storage permission granted at startup');
          }
        },
      );
    } else {
      debugPrint('Storage permission already granted at startup');
    }
  } catch (e) {
    debugPrint('Error requesting storage permission at startup: $e');
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  MyAppState createState() => MyAppState();
}

class MyAppState extends State<MyApp> with WidgetsBindingObserver {
  // Track last backup time to prevent too frequent backups
  DateTime? _lastBackupTime;
  static const _minBackupInterval = Duration(minutes: 5);
  
  @override
  void initState() {
    super.initState();
    // Register for app lifecycle callbacks
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    // Unregister from lifecycle callbacks
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    
    // Create automatic backup when app is closed/detached/paused (mobile only)
    // Skip on web - dart:io is not supported on web platform
    if (!kIsWeb && (state == AppLifecycleState.detached || 
        state == AppLifecycleState.paused)) {
      _performAutoBackup();
    }
    
    // Handle navigation from notification tap when app resumes
    if (state == AppLifecycleState.resumed) {
      _handleNotificationNavigation();
    }
  }

  /// Handle navigation from notification tap
  Future<void> _handleNotificationNavigation() async {
    final notificationService = LocalNotificationService();
    final customerId = notificationService.getPendingNavigation();
    
    if (customerId != null && customerId.isNotEmpty) {
      // Navigate to credit management page with the customer
      // Use navigatorKey to navigate from outside of widget tree
      final navigatorState = router.routerDelegate.navigatorKey.currentState;
      if (navigatorState != null) {
        // Navigate to credit management page with customer ID parameter
        router.push('/credit-management?customerId=$customerId');
      }
    }
  }

  Future<void> _performAutoBackup() async {
    try {
      // Check if enough time has passed since last backup
      final now = DateTime.now();
      if (_lastBackupTime != null && 
          now.difference(_lastBackupTime!) < _minBackupInterval) {
        // Skip backup if it was done less than 5 minutes ago
        return;
      }
      
      // Check if we have storage permission before attempting backup
      final hasPermission = await FileUtils.isManageExternalStorageGranted();
      
      if (!hasPermission) {
        debugPrint('Auto-backup skipped: Storage permission not granted');
        return;
      }
      
      // Perform backup in background
      final result = await BackupService.createBackup();
      
      result.fold(
        (failure) {
          debugPrint('Auto-backup failed: ${failure.message}');
        },
        (backupResult) {
          _lastBackupTime = now;
          debugPrint('Auto-backup successful: ${backupResult.backupPath}');
        },
      );
    } catch (e) {
      // Silent fail - backup is automatic and shouldn't interrupt user
      debugPrint('Auto-backup error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ProductBloc>(
            create: (context) => di.sl<ProductBloc>()..add(LoadProducts())),
        BlocProvider<ShopBloc>(
            create: (context) => di.sl<ShopBloc>()..add(LoadShopEvent())),
        BlocProvider<ScanModeCubit>(
            create: (context) => ScanModeCubit()),
        BlocProvider<BillingBloc>(
            create: (context) => BillingBloc(
                  getProductByBarcodeUseCase: di.sl(),
                  scanModeCubit: context.read<ScanModeCubit>(),
                )),
        BlocProvider<PrinterBloc>(
            create: (context) => di.sl<PrinterBloc>()..add(InitPrinterEvent())),
        BlocProvider<AppConfigBloc>(
            create: (context) => di.sl<AppConfigBloc>()),
        BlocProvider<InventoryAlertCubit>(
            create: (context) => di.sl<InventoryAlertCubit>()),
        BlocProvider<CustomerBloc>(
            create: (context) => di.sl<CustomerBloc>()),
        BlocProvider<SupplierBloc>(
            create: (context) => di.sl<SupplierBloc>()..add(LoadSuppliers())),
        BlocProvider<PurchaseEntryCubit>(
            create: (context) => di.sl<PurchaseEntryCubit>()),
        BlocProvider<PurchaseHistoryBloc>(
            create: (context) => di.sl<PurchaseHistoryBloc>()),
      ],
      child: MaterialApp.router(
        title: 'Billing App',
        theme: AppTheme.lightTheme,
        routerConfig: router,
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
