import 'package:equatable/equatable.dart';

enum CreditTransactionType {
  payment, // Payment received - reduces balance
  bill,    // Bill/Sale - increases balance
}

class CreditTransaction extends Equatable {
  final String transactionId;
  final String customerId;
  final double amount;
  final DateTime date;
  final CreditTransactionType type;
  final String? description;
  final String? relatedSaleId; // If this is a credit sale, link to the sale record
  final DateTime? dueDate; // Due date for credit payments

  const CreditTransaction({
    required this.transactionId,
    required this.customerId,
    required this.amount,
    required this.date,
    required this.type,
    this.description,
    this.relatedSaleId,
    this.dueDate,
  });

  /// Returns positive amount for bills, negative for payments (for display purposes)
  double get signedAmount => type == CreditTransactionType.bill ? amount : -amount;

  @override
  List<Object?> get props => [
        transactionId,
        customerId,
        amount,
        date,
        type,
        description,
        relatedSaleId,
        dueDate,
      ];
}
