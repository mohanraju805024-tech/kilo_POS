part of 'credit_bloc.dart';

abstract class CreditEvent extends Equatable {
  const CreditEvent();

  @override
  List<Object?> get props => [];
}

/// Load all customers with credit balance
class LoadCustomersWithCreditEvent extends CreditEvent {}

/// Load transactions for a specific customer
class LoadCustomerTransactionsEvent extends CreditEvent {
  final String customerId;

  const LoadCustomerTransactionsEvent(this.customerId);

  @override
  List<Object?> get props => [customerId];
}

/// Process a credit sale
class ProcessCreditSaleEvent extends CreditEvent {
  final String customerId;
  final double amount;
  final String? description;
  final String? relatedSaleId;

  const ProcessCreditSaleEvent({
    required this.customerId,
    required this.amount,
    this.description,
    this.relatedSaleId,
  });

  @override
  List<Object?> get props => [customerId, amount, description, relatedSaleId];
}

/// Record a credit payment
class RecordPaymentEvent extends CreditEvent {
  final String customerId;
  final double amount;
  final String? description;

  const RecordPaymentEvent({
    required this.customerId,
    required this.amount,
    this.description,
  });

  @override
  List<Object?> get props => [customerId, amount, description];
}

/// Record a manual bill
class RecordBillEvent extends CreditEvent {
  final String customerId;
  final double amount;
  final String? description;

  const RecordBillEvent({
    required this.customerId,
    required this.amount,
    this.description,
  });

  @override
  List<Object?> get props => [customerId, amount, description];
}

/// Select a customer to view their ledger
class SelectCustomerEvent extends CreditEvent {
  final String customerId;

  const SelectCustomerEvent(this.customerId);

  @override
  List<Object?> get props => [customerId];
}

/// Update customer's due reminder date
class UpdateDueReminderDateEvent extends CreditEvent {
  final String customerId;
  final DateTime? dueReminderDate;

  const UpdateDueReminderDateEvent({
    required this.customerId,
    this.dueReminderDate,
  });

  @override
  List<Object?> get props => [customerId, dueReminderDate];
}
