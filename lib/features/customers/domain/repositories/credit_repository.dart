import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failure.dart';
import '../entities/customer.dart';
import '../entities/credit_transaction.dart';

abstract class CreditRepository {
  /// Get all customers with non-zero credit balance
  Future<Either<Failure, List<Customer>>> getCustomersWithCredit();

  /// Get credit transactions for a specific customer
  Future<Either<Failure, List<CreditTransaction>>> getTransactionsByCustomerId(String customerId);

  /// Process a credit sale - adds to customer's credit balance
  Future<Either<Failure, void>> processCreditSale({
    required String customerId,
    required double amount,
    String? description,
    String? relatedSaleId,
    DateTime? dueDate,
  });

  /// Record a credit payment - reduces customer's credit balance
  Future<Either<Failure, void>> recordPayment({
    required String customerId,
    required double amount,
    String? description,
  });

  /// Record a manual bill/charge - adds to customer's credit balance
  Future<Either<Failure, void>> recordBill({
    required String customerId,
    required double amount,
    String? description,
  });

  /// Get a specific customer by ID
  Future<Either<Failure, Customer>> getCustomerById(String id);

  /// Update customer credit balance directly
  Future<Either<Failure, void>> updateCustomerCreditBalance(String customerId, double newBalance);
}
