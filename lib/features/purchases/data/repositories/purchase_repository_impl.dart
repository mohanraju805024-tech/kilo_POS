import 'package:fpdart/fpdart.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../core/data/hive_database.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/service/local_notification_service.dart';
import '../../../product/data/models/product_model.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/purchase_record.dart';
import '../../domain/repositories/purchase_repository.dart';
import '../../domain/repositories/supplier_repository.dart';
import '../models/purchase_record_model.dart';

class PurchaseRepositoryImpl implements PurchaseRepository {
  final SupplierRepository supplierRepository;

  PurchaseRepositoryImpl({required this.supplierRepository});

  @override
  Future<Either<Failure, List<PurchaseRecord>>> getPurchases() async {
    try {
      // Check if box is open, if not try to reopen
      if (!Hive.isBoxOpen(HiveDatabase.purchaseBoxName)) {
        await Hive.openBox<PurchaseRecordModel>(HiveDatabase.purchaseBoxName);
      }
      final box = HiveDatabase.purchaseBox;
      final purchases = box.values.toList();
      // Sort by date descending (newest first)
      purchases.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return Right(purchases);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<PurchaseRecord>>> getPurchasesByDateRange(
      DateTime from, DateTime to) async {
    try {
      // Check if box is open, if not try to reopen
      if (!Hive.isBoxOpen(HiveDatabase.purchaseBoxName)) {
        await Hive.openBox<PurchaseRecordModel>(HiveDatabase.purchaseBoxName);
      }
      final box = HiveDatabase.purchaseBox;
      final purchases = box.values.where((purchase) {
        return purchase.createdAt.isAfter(from.subtract(const Duration(days: 1))) &&
            purchase.createdAt.isBefore(to.add(const Duration(days: 1)));
      }).toList();
      // Sort by date descending
      purchases.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return Right(purchases);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, PurchaseRecord>> getPurchaseById(String id) async {
    try {
      // Check if box is open, if not try to reopen
      if (!Hive.isBoxOpen(HiveDatabase.purchaseBoxName)) {
        await Hive.openBox<PurchaseRecordModel>(HiveDatabase.purchaseBoxName);
      }
      final box = HiveDatabase.purchaseBox;
      final purchase = box.get(id);
      if (purchase == null) {
        return Left(CacheFailure('Purchase not found'));
      }
      return Right(purchase);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> savePurchase(PurchaseRecord purchase) async {
    try {
      // Check if box is open, if not try to reopen
      if (!Hive.isBoxOpen(HiveDatabase.purchaseBoxName)) {
        await Hive.openBox<PurchaseRecordModel>(HiveDatabase.purchaseBoxName);
      }
      // Also ensure product box is open for inventory updates
      if (!Hive.isBoxOpen(HiveDatabase.productBoxName)) {
        await Hive.openBox<ProductModel>(HiveDatabase.productBoxName);
      }
      final box = HiveDatabase.purchaseBox;
      final model = PurchaseRecordModel.fromEntity(purchase);
      await box.put(model.id, model);

      // Update inventory for each item
      await _updateInventory(purchase.items, isNew: true);

      // Handle credit math: If payment method is Credit, add to supplier's outstanding balance
      if (purchase.paymentMethod == PaymentMethod.credit) {
        await supplierRepository.updateCreditBalance(
          purchase.supplierId,
          purchase.totalAmount,
        );

        // Schedule notification if due date is set
        if (purchase.dueDate != null) {
          await _scheduleDueDateNotification(
            purchaseId: purchase.id,
            supplierName: purchase.supplierName,
            amount: purchase.totalAmount,
            dueDate: purchase.dueDate!,
          );
        }
      }

      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  /// Schedule a notification for credit purchase due date
  Future<void> _scheduleDueDateNotification({
    required String purchaseId,
    required String supplierName,
    required double amount,
    required DateTime dueDate,
  }) async {
    final notificationService = LocalNotificationService();
    
    // Generate a unique notification ID from the purchase ID
    final notificationId = purchaseId.hashCode.abs() % 2147483647;
    
    final title = 'Payment Due';
    final body = 'Payment of ₹${amount.toStringAsFixed(2)} is due today for supplier $supplierName.';
    
    await notificationService.scheduleDueDateNotification(
      id: notificationId,
      title: title,
      body: body,
      dueDate: dueDate,
    );
  }

  @override
  Future<Either<Failure, void>> updatePurchase(PurchaseRecord purchase) async {
    try {
      // Check if box is open, if not try to reopen
      if (!Hive.isBoxOpen(HiveDatabase.purchaseBoxName)) {
        await Hive.openBox<PurchaseRecordModel>(HiveDatabase.purchaseBoxName);
      }
      // Also ensure product box is open for inventory updates
      if (!Hive.isBoxOpen(HiveDatabase.productBoxName)) {
        await Hive.openBox<ProductModel>(HiveDatabase.productBoxName);
      }
      
      // Get the original purchase to reverse its inventory effect and credit
      final box = HiveDatabase.purchaseBox;
      final originalPurchase = box.get(purchase.id);

      if (originalPurchase != null) {
        // Reverse original inventory
        await _updateInventory(originalPurchase.items, isNew: false);

        // Handle credit delta for original purchase
        // If original was Credit, subtract the old amount from supplier's balance
        if (originalPurchase.paymentMethod == PaymentMethod.credit) {
          await supplierRepository.updateCreditBalance(
            originalPurchase.supplierId,
            -originalPurchase.totalAmount,
          );
          
          // Cancel original notification if it existed
          if (originalPurchase.dueDate != null) {
            await _cancelDueDateNotification(purchase.id);
          }
        }
      }

      // Save new purchase
      final model = PurchaseRecordModel.fromEntity(purchase);
      await box.put(model.id, model);

      // Apply new inventory
      await _updateInventory(purchase.items, isNew: true);

      // Handle credit for new purchase
      // If new is Credit, add the new amount to supplier's balance
      if (purchase.paymentMethod == PaymentMethod.credit) {
        await supplierRepository.updateCreditBalance(
          purchase.supplierId,
          purchase.totalAmount,
        );
        
        // Schedule new notification if due date is set
        if (purchase.dueDate != null) {
          await _scheduleDueDateNotification(
            purchaseId: purchase.id,
            supplierName: purchase.supplierName,
            amount: purchase.totalAmount,
            dueDate: purchase.dueDate!,
          );
        }
      }

      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  /// Cancel a scheduled notification
  Future<void> _cancelDueDateNotification(String purchaseId) async {
    final notificationService = LocalNotificationService();
    final notificationId = purchaseId.hashCode.abs() % 2147483647;
    await notificationService.cancelNotification(notificationId);
  }

  @override
  Future<Either<Failure, void>> deletePurchase(String id) async {
    try {
      // Check if box is open, if not try to reopen
      if (!Hive.isBoxOpen(HiveDatabase.purchaseBoxName)) {
        await Hive.openBox<PurchaseRecordModel>(HiveDatabase.purchaseBoxName);
      }
      // Also ensure product box is open for inventory updates
      if (!Hive.isBoxOpen(HiveDatabase.productBoxName)) {
        await Hive.openBox<ProductModel>(HiveDatabase.productBoxName);
      }
      
      final box = HiveDatabase.purchaseBox;
      final purchase = box.get(id);

      if (purchase != null) {
        // Reverse inventory before deleting
        await _updateInventory(purchase.items, isNew: false);

        // If purchase was on credit, reverse the supplier's outstanding balance
        if (purchase.paymentMethod == PaymentMethod.credit) {
          await supplierRepository.updateCreditBalance(
            purchase.supplierId,
            -purchase.totalAmount,
          );
          
          // Cancel notification if due date was set
          if (purchase.dueDate != null) {
            await _cancelDueDateNotification(id);
          }
        }
      }

      await box.delete(id);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  Future<void> _updateInventory(
    List<dynamic> items, {
    required bool isNew,
  }) async {
    final productBox = HiveDatabase.productBox;

    for (final item in items) {
      final productId = item.productId;
      final quantity = item.quantity;

      final existingProduct = productBox.get(productId);
      if (existingProduct != null) {
        final newStock = isNew
            ? existingProduct.stock + quantity.toInt()
            : existingProduct.stock - quantity.toInt();

        final updatedProduct = ProductModel(
          id: existingProduct.id,
          name: existingProduct.name,
          barcode: existingProduct.barcode,
          price: item.purchasePrice, // Update purchase price
          stock: newStock.toInt(),
          ws: item.ws,
          mrp: item.mrp,
          batchNo: existingProduct.batchNo,
        );

        await productBox.put(productId, updatedProduct);
      }
    }
  }
}
