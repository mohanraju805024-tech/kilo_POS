import 'package:fpdart/fpdart.dart';
import '../../../../core/data/hive_database.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/service/local_notification_service.dart';
import '../../domain/entities/customer.dart';
import '../../domain/entities/credit_transaction.dart';
import '../../domain/repositories/credit_repository.dart';
import '../models/customer_model.dart';
import '../models/credit_transaction_model.dart';

class CreditRepositoryImpl implements CreditRepository {
  @override
  Future<Either<Failure, List<Customer>>> getCustomersWithCredit() async {
    try {
      final customerBox = HiveDatabase.customerBox;
      final customers = customerBox.values
          .where((c) => c.creditBalance > 0)
          .map((c) => c.toEntity())
          .toList();
      // Sort by name
      customers.sort((a, b) => a.name.compareTo(b.name));
      return Right(customers);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<CreditTransaction>>> getTransactionsByCustomerId(
      String customerId) async {
    try {
      final box = HiveDatabase.creditTransactionBox;
      final transactions = box.values
          .where((t) => t.customerId == customerId)
          .map((t) => t.toEntity())
          .toList();
      // Sort by date, most recent first
      transactions.sort((a, b) => b.date.compareTo(a.date));
      return Right(transactions);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> processCreditSale({
    required String customerId,
    required double amount,
    String? description,
    String? relatedSaleId,
    DateTime? dueDate,
  }) async {
    try {
      // Create the transaction record
      final transaction = CreditTransactionModel(
        transactionId: DateTime.now().millisecondsSinceEpoch.toString(),
        customerId: customerId,
        amount: amount,
        date: DateTime.now(),
        type: 'bill', // Credit sale is a bill - increases balance
        description: description ?? 'Credit Sale',
        relatedSaleId: relatedSaleId,
        dueDate: dueDate,
      );

      // Save the transaction
      final box = HiveDatabase.creditTransactionBox;
      await box.put(transaction.transactionId, transaction);

      // Update customer balance
      await _updateCustomerBalance(customerId, amount, isPayment: false);

      // Schedule notification if due date is set
      if (dueDate != null) {
        await _scheduleDueDateNotification(
          transactionId: transaction.transactionId,
          customerId: customerId,
          amount: amount,
          dueDate: dueDate,
        );
      }

      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  /// Schedule a notification for credit sale due date
  Future<void> _scheduleDueDateNotification({
    required String transactionId,
    required String customerId,
    required double amount,
    required DateTime dueDate,
  }) async {
    final notificationService = LocalNotificationService();
    
    // Get customer name for notification
    final customerBox = HiveDatabase.customerBox;
    final customer = customerBox.get(customerId);
    final customerName = customer?.name ?? 'Customer';
    
    // Generate a unique notification ID from the transaction ID
    final notificationId = transactionId.hashCode.abs() % 2147483647;
    
    final title = 'Payment Due';
    final body = 'Payment of ₹${amount.toStringAsFixed(2)} is due today for customer $customerName.';
    
    await notificationService.scheduleDueDateNotification(
      id: notificationId,
      title: title,
      body: body,
      dueDate: dueDate,
      payload: customerId, // Pass customer ID for navigation
    );
  }

  /// Cancel a scheduled notification
  Future<void> _cancelDueDateNotification(String transactionId) async {
    final notificationService = LocalNotificationService();
    final notificationId = transactionId.hashCode.abs() % 2147483647;
    await notificationService.cancelNotification(notificationId);
  }

  @override
  Future<Either<Failure, void>> recordPayment({
    required String customerId,
    required double amount,
    String? description,
  }) async {
    try {
      // Get current customer balance before payment
      final customerBox = HiveDatabase.customerBox;
      final customer = customerBox.get(customerId);
      final previousBalance = customer?.creditBalance ?? 0;

      // Create the transaction record
      final transaction = CreditTransactionModel(
        transactionId: DateTime.now().millisecondsSinceEpoch.toString(),
        customerId: customerId,
        amount: amount,
        date: DateTime.now(),
        type: 'payment', // Payment reduces balance
        description: description ?? 'Payment Received',
      );

      // Save the transaction
      final box = HiveDatabase.creditTransactionBox;
      await box.put(transaction.transactionId, transaction);

      // Update customer balance (reduce it)
      await _updateCustomerBalance(customerId, -amount, isPayment: true);

      // Cancel notifications if balance is now zero or fully paid
      final newBalance = previousBalance - amount;
      if (newBalance <= 0) {
        await _cancelAllCustomerNotifications(customerId);
      }

      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  /// Cancel all pending notifications for a customer
  Future<void> _cancelAllCustomerNotifications(String customerId) async {
    final notificationService = LocalNotificationService();
    final transactionBox = HiveDatabase.creditTransactionBox;

    // Find all bill transactions with due dates for this customer
    final transactions = transactionBox.values
        .where((t) => t.customerId == customerId && 
                      t.type == 'bill' && 
                      t.dueDate != null)
        .toList();

    // Cancel notification for each transaction
    for (final transaction in transactions) {
      final notificationId = transaction.transactionId.hashCode.abs() % 2147483647;
      await notificationService.cancelNotification(notificationId);
    }
  }

  @override
  Future<Either<Failure, void>> recordBill({
    required String customerId,
    required double amount,
    String? description,
  }) async {
    try {
      // Create the transaction record
      final transaction = CreditTransactionModel(
        transactionId: DateTime.now().millisecondsSinceEpoch.toString(),
        customerId: customerId,
        amount: amount,
        date: DateTime.now(),
        type: 'bill', // Bill increases balance
        description: description ?? 'Manual Bill',
      );

      // Save the transaction
      final box = HiveDatabase.creditTransactionBox;
      await box.put(transaction.transactionId, transaction);

      // Update customer balance (increase it)
      await _updateCustomerBalance(customerId, amount, isPayment: false);

      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Customer>> getCustomerById(String id) async {
    try {
      final box = HiveDatabase.customerBox;
      final customer = box.get(id);
      if (customer != null) {
        return Right(customer.toEntity());
      }
      return Left(CacheFailure('Customer not found'));
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateCustomerCreditBalance(
      String customerId, double newBalance) async {
    try {
      final box = HiveDatabase.customerBox;
      final customer = box.get(customerId);
      if (customer != null) {
        customer.creditBalance = newBalance;
        await customer.save();
        return const Right(null);
      }
      return Left(CacheFailure('Customer not found'));
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  /// Helper method to update customer balance
  Future<void> _updateCustomerBalance(
    String customerId,
    double amount, {
    required bool isPayment,
  }) async {
    final box = HiveDatabase.customerBox;
    final customer = box.get(customerId);
    if (customer != null) {
      // For payments: subtract from balance (amount is negative)
      // For bills: add to balance (amount is positive)
      final newBalance = customer.creditBalance + amount;
      customer.creditBalance = newBalance < 0 ? 0 : newBalance; // Prevent negative
      await customer.save();
    }
  }
}
