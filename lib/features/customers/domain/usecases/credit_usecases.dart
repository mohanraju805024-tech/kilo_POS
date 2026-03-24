import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/customer.dart';
import '../entities/credit_transaction.dart';
import '../repositories/credit_repository.dart';

/// Use case to get all customers with non-zero credit balance
class GetCustomersWithCredit implements UseCase<List<Customer>, NoParams> {
  final CreditRepository repository;

  GetCustomersWithCredit(this.repository);

  @override
  Future<Either<Failure, List<Customer>>> call(NoParams params) {
    return repository.getCustomersWithCredit();
  }
}

/// Use case to get credit transactions for a customer
class GetCreditTransactions implements UseCase<List<CreditTransaction>, String> {
  final CreditRepository repository;

  GetCreditTransactions(this.repository);

  @override
  Future<Either<Failure, List<CreditTransaction>>> call(String customerId) {
    return repository.getTransactionsByCustomerId(customerId);
  }
}

/// Parameters for processing a credit sale
class CreditSaleParams {
  final String customerId;
  final double amount;
  final String? description;
  final String? relatedSaleId;
  final DateTime? dueDate;

  CreditSaleParams({
    required this.customerId,
    required this.amount,
    this.description,
    this.relatedSaleId,
    this.dueDate,
  });
}

/// Use case to process a credit sale
class ProcessCreditSale implements UseCase<void, CreditSaleParams> {
  final CreditRepository repository;

  ProcessCreditSale(this.repository);

  @override
  Future<Either<Failure, void>> call(CreditSaleParams params) {
    return repository.processCreditSale(
      customerId: params.customerId,
      amount: params.amount,
      description: params.description,
      relatedSaleId: params.relatedSaleId,
      dueDate: params.dueDate,
    );
  }
}

/// Parameters for recording a payment
class PaymentParams {
  final String customerId;
  final double amount;
  final String? description;

  PaymentParams({
    required this.customerId,
    required this.amount,
    this.description,
  });
}

/// Use case to record a credit payment
class RecordCreditPayment implements UseCase<void, PaymentParams> {
  final CreditRepository repository;

  RecordCreditPayment(this.repository);

  @override
  Future<Either<Failure, void>> call(PaymentParams params) {
    return repository.recordPayment(
      customerId: params.customerId,
      amount: params.amount,
      description: params.description,
    );
  }
}

/// Parameters for recording a manual bill
class BillParams {
  final String customerId;
  final double amount;
  final String? description;

  BillParams({
    required this.customerId,
    required this.amount,
    this.description,
  });
}

/// Use case to record a manual bill
class RecordCreditBill implements UseCase<void, BillParams> {
  final CreditRepository repository;

  RecordCreditBill(this.repository);

  @override
  Future<Either<Failure, void>> call(BillParams params) {
    return repository.recordBill(
      customerId: params.customerId,
      amount: params.amount,
      description: params.description,
    );
  }
}

/// Use case to get a customer by ID
class GetCustomerById implements UseCase<Customer, String> {
  final CreditRepository repository;

  GetCustomerById(this.repository);

  @override
  Future<Either<Failure, Customer>> call(String id) {
    return repository.getCustomerById(id);
  }
}
