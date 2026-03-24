part of 'credit_bloc.dart';

abstract class CreditState extends Equatable {
  const CreditState();

  @override
  List<Object?> get props => [];
}

/// Initial state
class CreditInitial extends CreditState {}

/// Loading customers with credit
class CreditLoading extends CreditState {}

/// Loaded customers with credit balance
class CreditCustomersLoaded extends CreditState {
  final List<Customer> customers;

  const CreditCustomersLoaded(this.customers);

  @override
  List<Object?> get props => [customers];
}

/// Loading transactions for a customer
class CreditTransactionsLoading extends CreditState {}

/// Loaded transactions for a customer
class CreditTransactionsLoaded extends CreditState {
  final Customer customer;
  final List<CreditTransaction> transactions;

  const CreditTransactionsLoaded({
    required this.customer,
    required this.transactions,
  });

  @override
  List<Object?> get props => [customer, transactions];
}

/// Processing credit sale/payment/bill
class CreditProcessing extends CreditState {}

/// Success state after operation
class CreditOperationSuccess extends CreditState {
  final String message;
  final Customer? customer;
  final List<CreditTransaction>? transactions;

  const CreditOperationSuccess({
    required this.message,
    this.customer,
    this.transactions,
  });

  @override
  List<Object?> get props => [message, customer, transactions];
}

/// Error state
class CreditError extends CreditState {
  final String message;

  const CreditError(this.message);

  @override
  List<Object?> get props => [message];
}
